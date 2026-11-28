import 'loader_provenance.dart';

/// A detect answer as web/inference/inference_worker.mjs sends it: two cats on two_cats.jpg, CPU build.
Map<String, Object?> detectReply() => {
  'id': 3,
  'ok': true,
  'provenance': loaderProvenance(
    {
      'build': 'cpu',
      'provider': 'wasm',
      'reason': 'no-adapter',
      'model': {
        'name': 'deim_dfine_n_coco',
        'file': 'deim_dfine_n_coco.onnx',
        'sha256':
            '0bf16e851fd6471653b5f8243bac2d65db05e353cdf2a7b9181b2a58e94d09bd',
        'size': 15540167,
        'release': {
          'repository': 'Kataglyphis/ModelANT',
          'tag': 'deim_dfine_n_coco-v2',
        },
        'cached': false,
      },
      'session': {
        'placements': {'CPUExecutionProvider': 717},
        'nodes': 717,
        'on_provider': 717,
        'share': 1.0,
        'proven': true,
      },
    },
    {'adapter': null},
  ),
  'width': 640,
  'height': 480,
  'detections': [
    {
      'box': [10.5, 200, 300, 470],
      'score': 0.93,
      'class': 15,
      'label': 'cat',
    },
    {
      'box': [320, 180, 630, 475],
      'score': 0.88,
      'class': 15,
      'label': 'cat',
    },
  ],
  'ms': {'decode': 12.5, 'preprocess': 8, 'run': 510, 'postprocess': 0.5},
};
