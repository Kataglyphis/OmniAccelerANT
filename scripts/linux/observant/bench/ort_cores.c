// Times one ONNX detector with any libonnxruntime, so that every board and both of the K3's core types get the same test.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <fcntl.h>
#include <onnxruntime_c_api.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

enum { SIDE = 640, INPUT = 3 * SIDE * SIDE, ROW = 6, CAT = 15, WARM_UP = 3, MIN_RUNS = 5, MAX_RUNS = 10000 };
static const float SURE = 0.4f;

typedef struct { OrtThreadWorkerFn work; void *param; } Job;
typedef struct { const char *library, *place, *model, *input; int threads; double seconds; } Setting;

static const OrtApi *ort;
static int on_ai_cores;

static void fail(const char *what) {
  fprintf(stderr, "%s\n", what);
  _exit(1);
}

static void must(OrtStatus *status) {
  if (status) fail(ort->GetErrorMessage(status));
}

// The kernel moves a thread to the A100 cores only before its first vector instruction, so each one registers itself.
static void enter_cores(void) {
  if (!on_ai_cores) return;
  int entry = open("/proc/set_ai_thread", O_WRONLY);
  if (entry < 0 || write(entry, "0", 1) != 1) fail("cannot enter the AI cores through /proc/set_ai_thread");
  close(entry);
}

static void *work_there(void *raw) {
  Job job = *(Job *)raw;
  free(raw);
  enter_cores();
  job.work(job.param);
  return NULL;
}

static OrtCustomThreadHandle start_thread(void *unused, OrtThreadWorkerFn work, void *param) {
  (void)unused;
  Job *job = malloc(sizeof *job);
  pthread_t *thread = malloc(sizeof *thread);
  if (!job || !thread) fail("out of memory");
  *job = (Job){work, param};
  if (pthread_create(thread, NULL, work_there, job)) fail("cannot start a thread");
  return (OrtCustomThreadHandle)thread;
}

static void join_thread(OrtCustomThreadHandle handle) {
  pthread_join(*(pthread_t *)handle, NULL);
  free((void *)handle);
}

static double now_ms(void) {
  struct timespec now;
  clock_gettime(CLOCK_MONOTONIC, &now);
  return now.tv_sec * 1e3 + now.tv_nsec / 1e6;
}

static int by_size(const void *left, const void *right) {
  double difference = *(const double *)left - *(const double *)right;
  return (difference > 0) - (difference < 0);
}

static const char *load_runtime(const char *path) {
  void *library = dlopen(path, RTLD_NOW);
  if (!library) fail(dlerror());
  const OrtApiBase *(*get_base)(void) = (const OrtApiBase *(*)(void))dlsym(library, "OrtGetApiBase");
  if (!get_base) fail("the library has no OrtGetApiBase");
  ort = get_base()->GetApi(ORT_API_VERSION);
  if (!ort) fail("the library is older than these headers");
  return get_base()->GetVersionString();
}

static void use_plugin(OrtEnv *env, OrtSessionOptions *options, const char *path, const char *threads) {
#if ORT_API_VERSION >= 22
  const OrtEpDevice *const *devices;
  const OrtEpDevice *chosen = NULL;
  size_t count;
  must(ort->RegisterExecutionProviderLibrary(env, "spacemit_ep", path));
  must(ort->GetEpDevices(env, &devices, &count));
  for (size_t i = 0; i < count && !chosen; i++) {
    if (!strcmp(ort->EpDevice_EpName(devices[i]), "SpacemiTExecutionProvider")) chosen = devices[i];
  }
  if (!chosen) fail("the plugin offers no SpacemiT device");
  must(ort->AddSessionConfigEntry(options, "session.intra_op.allow_spinning", "0"));
  const char *const names[] = {"SPACEMIT_EP_IMPL_BACKEND", "SPACEMIT_EP_INTRA_THREAD_NUM"};
  const char *const values[] = {"default", threads};
  must(ort->SessionOptionsAppendExecutionProvider_V2(options, env, &chosen, 1, names, values, 2));
#else
  (void)env, (void)options, (void)path, (void)threads;
  fail("a plugin needs the headers of ONNX Runtime 1.22 or later");
#endif
}

static OrtSession *open_model(const Setting *setting) {
  OrtEnv *env;
  OrtSessionOptions *options;
  OrtSession *session;
  must(ort->CreateEnv(ORT_LOGGING_LEVEL_ERROR, "ort_cores", &env));
  must(ort->CreateSessionOptions(&options));
  if (strchr(setting->place, '/')) {
    char threads[12];
    snprintf(threads, sizeof threads, "%d", setting->threads);
    must(ort->SetIntraOpNumThreads(options, 1));
    use_plugin(env, options, setting->place, threads);
  } else {
    must(ort->SetIntraOpNumThreads(options, setting->threads));
    must(ort->SessionOptionsSetCustomCreateThreadFn(options, start_thread));
    must(ort->SessionOptionsSetCustomJoinThreadFn(options, join_thread));
  }
  must(ort->CreateSession(env, setting->model, options, &session));
  return session;
}

static OrtValue *read_input(const char *path) {
  const size_t bytes = INPUT * sizeof(float);
  const int64_t shape[] = {1, 3, SIDE, SIDE};
  float *pixels = malloc(bytes);
  FILE *file = fopen(path, "rb");
  if (!pixels || !file || fseek(file, -(long)bytes, SEEK_END) || fread(pixels, 1, bytes, file) != bytes) fail("cannot read the input");
  fclose(file);
  OrtMemoryInfo *memory;
  OrtValue *input = NULL;
  must(ort->CreateCpuMemoryInfo(OrtArenaAllocator, OrtMemTypeDefault, &memory));
  must(ort->CreateTensorWithDataAsOrtValue(memory, pixels, bytes, shape, 4, ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT, &input));
  return input;
}

static void print_cats(OrtValue *output) {
  float *row;
  size_t count;
  OrtTensorTypeAndShapeInfo *info;
  must(ort->GetTensorMutableData(output, (void **)&row));
  must(ort->GetTensorTypeAndShape(output, &info));
  must(ort->GetTensorShapeElementCount(info, &count));
  const char *comma = "";
  for (const float *end = row + count; row + ROW <= end; row += ROW) {
    if ((int)row[5] != CAT || row[4] < SURE) continue;
    printf("%s%.2f", comma, row[4]);
    comma = ", ";
  }
}

static void *measure(void *raw) {
  const Setting *setting = raw;
  static double times[MAX_RUNS];
  enter_cores();
  const char *version = load_runtime(setting->library);
  OrtSession *session = open_model(setting);
  const OrtValue *input = read_input(setting->input);
  OrtAllocator *allocator;
  char *input_name, *output_name;
  must(ort->GetAllocatorWithDefaultOptions(&allocator));
  must(ort->SessionGetInputName(session, 0, allocator, &input_name));
  must(ort->SessionGetOutputName(session, 0, allocator, &output_name));

  int runs = -WARM_UP;
  double until = 0;
  OrtValue *output = NULL;
  while (runs < MIN_RUNS || (runs < MAX_RUNS && now_ms() < until)) {
    if (output) ort->ReleaseValue(output);
    output = NULL;
    double began = now_ms();
    must(ort->Run(session, NULL, (const char *const *)&input_name, &input, 1, (const char *const *)&output_name, 1, &output));
    if (runs >= 0) times[runs] = now_ms() - began;
    if (++runs == 0) until = now_ms() + setting->seconds * 1e3;
  }
  qsort(times, runs, sizeof *times, by_size);
  printf("RESULT {\"onnx_runtime\": \"%s\", \"ms\": %.1f, \"ms_p95\": %.1f, \"ms_min\": %.1f, \"ms_max\": %.1f, \"runs\": %d, \"cats\": [",
         version, times[runs / 2], times[runs * 95 / 100], times[0], times[runs - 1], runs);
  print_cats(output);
  printf("]}\n");
  fflush(stdout);
  _exit(0);
}

int main(int count, char **values) {
  if (count != 7) fail("usage: ort_cores LIBONNXRUNTIME THREADS cpu|ai|/PATH/TO/PLUGIN.so MODEL INPUT.npy SECONDS");
  Setting setting = {values[1], values[3], values[4], values[5], atoi(values[2]), atof(values[6])};
  on_ai_cores = strcmp(values[3], "ai") == 0;
  // The first thread has already used vectors, so the measurement gets one of its own.
  pthread_t thread;
  if (pthread_create(&thread, NULL, measure, &setting)) fail("cannot start a thread");
  pthread_join(thread, NULL);
  return 0;
}
