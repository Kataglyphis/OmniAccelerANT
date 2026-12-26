#requires -Version 7.0

# The fake self-check is a C# program built with the .NET Framework's csc.exe, which only Windows has.
Describe 'Windows packaged ONNX self-check' -Skip:(-not $IsWindows) {
    BeforeAll {
        $script:check = Join-Path $PSScriptRoot '..\Test-OnnxSelfCheck.ps1'
        $script:compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
        $script:source = @'
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
class Probe {
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern uint GetLongPathName(string shortPath, StringBuilder longPath, uint size);
    // .NET Framework expands 8.3 names such as RUNNER~1 in the current directory but not in BaseDirectory.
    static string Canonical(string path) {
        StringBuilder buffer = new StringBuilder(32768);
        uint length = GetLongPathName(path, buffer, (uint)buffer.Capacity);
        if (length == 0 || length >= buffer.Capacity) throw new IOException("GetLongPathName failed for " + path);
        return buffer.ToString().TrimEnd('\\');
    }
    static int Mismatch(int code, string expected, string actual) {
        Console.Error.WriteLine("probe exit " + code + ": expected '" + expected + "', got '" + actual + "'");
        return code;
    }
    static int Main(string[] args) {
        bool detect = args.Length == 2 && args[0] == "--detect-check";
        bool text = args.Length == 2 && args[0] == "--text-check";
        if (!detect && !text && (args.Length != 1 || args[0] != "--onnx-check")) return 2;
        string mode = Environment.GetEnvironmentVariable("OMNI_FIXTURE_MODE");
        string device = Environment.GetEnvironmentVariable("KATAGLYPHIS_ORT_DEVICE");
        if (device == "dnnl") {
            if (mode == "lostdevice") return 0;
            Console.Error.WriteLine("KATAGLYPHIS_ORT_DEVICE='dnnl' is not in this package; it takes " +
                (mode == "otherdevice" ? "cuda" : "directml") + ", cpu and auto");
            return 1;
        }
        if (device == null) {
            string plugin = Path.Combine(Environment.CurrentDirectory, "onnxruntime_providers_cuda.dll");
            if (mode == "cudaran") return 0;
            Console.Error.WriteLine("ProviderUnavailable: CUDAExecutionProvider failed to register: " +
                (mode == "intree" ? "" : plugin + ": ") + "Error loading \"" + plugin + "\" which depends on \"cublasLt64_13.dll\" which is missing.");
            return 1;
        }
        if (device != "cpu" ||
            Environment.GetEnvironmentVariable("KATAGLYPHIS_ONNX_BACKEND") != "ort") return 3;
        string baseDirectory = Canonical(AppDomain.CurrentDomain.BaseDirectory);
        string ort = Environment.GetEnvironmentVariable("ORT_DYLIB_PATH");
        string packagedOrt = Canonical(Path.Combine(baseDirectory, "onnxruntime.dll"));
        if (Environment.GetEnvironmentVariable("KATAGLYPHIS_ONNX_MODEL") != null ||
            Environment.GetEnvironmentVariable("ONNX_ROOT") != null) return 4;
        if (ort == null || !File.Exists(ort) || Canonical(ort) != packagedOrt) return Mismatch(4, packagedOrt, ort);
        string current = Canonical(Directory.GetCurrentDirectory());
        if (current != baseDirectory) return Mismatch(5, baseDirectory, current);
        string windows = Environment.GetEnvironmentVariable("SystemRoot");
        if (Environment.GetEnvironmentVariable("PATH") != Path.Combine(windows, "System32") + ";" + windows) return 6;
        if (text) {
            // A missing directory must fail; a mode can make the app fail to decode or pass without a model.
            if (mode == "nodecode") return 1;
            if (mode == "anymodel") return 0;
            return Directory.Exists(args[1]) ? 0 : 1;
        }
        if (detect) {
            // The photo's name says whether it holds cats; a mode can make the app miss them or see some in a blank.
            if (!File.Exists(args[1])) return 7;
            bool cats = Path.GetFileName(args[1]).Contains("cats");
            if (mode == "miss") return 1;
            if (mode == "phantom") return 0;
            return cats ? 0 : 1;
        }
        switch (mode) {
            case "fail": return 17;
            case "hang": Thread.Sleep(30000); return 0;
            default: return 0;
        }
    }
}
'@
    }

    BeforeEach {
        $script:oldMode = $env:OMNI_FIXTURE_MODE
        $script:oldDevice = $env:KATAGLYPHIS_ORT_DEVICE
        $script:oldBackend = $env:KATAGLYPHIS_ONNX_BACKEND
        $script:oldModel = $env:KATAGLYPHIS_ONNX_MODEL
        $script:oldOrt = $env:ORT_DYLIB_PATH
        $script:oldOnnxRoot = $env:ONNX_ROOT
        $script:dir = Join-Path $TestDrive 'candidate'
        New-Item -ItemType Directory -Force -Path $script:dir | Out-Null
        $models = Join-Path $script:dir 'resources\models'
        New-Item -ItemType Directory -Force -Path $models | Out-Null
        Set-Content -LiteralPath (Join-Path $models 'deim_dfine_n_coco.onnx') -Value 'fixture'
        Set-Content -LiteralPath (Join-Path $script:dir 'onnxruntime.dll') -Value 'fixture'
        $fixture = Join-Path $script:dir 'probe.cs'
        Set-Content -LiteralPath $fixture -Value $script:source
        & $script:compiler /nologo "/out:$(Join-Path $script:dir 'omni_accelerant.exe')" $fixture
        if ($LASTEXITCODE -ne 0) { throw 'Could not compile standalone process fixture.' }
        $env:KATAGLYPHIS_ORT_DEVICE = 'cuda'
        $env:KATAGLYPHIS_ONNX_BACKEND = 'tract'
        $env:KATAGLYPHIS_ONNX_MODEL = 'external-model.onnx'
        $env:ORT_DYLIB_PATH = 'external-ort.dll'
        $env:ONNX_ROOT = 'external-runtime'
        Remove-Item Env:\OMNI_FIXTURE_MODE -ErrorAction SilentlyContinue
    }
    AfterEach {
        $env:OMNI_FIXTURE_MODE = $script:oldMode
        $env:KATAGLYPHIS_ORT_DEVICE = $script:oldDevice
        $env:KATAGLYPHIS_ONNX_BACKEND = $script:oldBackend
        $env:KATAGLYPHIS_ONNX_MODEL = $script:oldModel
        $env:ORT_DYLIB_PATH = $script:oldOrt
        $env:ONNX_ROOT = $script:oldOnnxRoot
    }
    It 'passes the argument and isolated CPU environment without changing the parent' {
        { & $script:check -AppDir $script:dir } | Should -Not -Throw
        $env:KATAGLYPHIS_ORT_DEVICE | Should -Be 'cuda'
        $env:KATAGLYPHIS_ONNX_MODEL | Should -Be 'external-model.onnx'
        $env:ORT_DYLIB_PATH | Should -Be 'external-ort.dll'
        $env:ONNX_ROOT | Should -Be 'external-runtime'
    }
    It 'rejects a nonzero self-check exit' {
        $env:OMNI_FIXTURE_MODE = 'fail'
        $message = try { & $script:check -AppDir $script:dir; '' } catch { $_.Exception.Message }
        $message | Should -Match 'exit code 17'
    }
    It 'requires a GPU package to know the provider it was built for' {
        { & $script:check -AppDir $script:dir -OrtProvider directml } | Should -Not -Throw
        foreach ($mode in 'lostdevice', 'otherdevice') {
            $env:OMNI_FIXTURE_MODE = $mode
            { & $script:check -AppDir $script:dir -OrtProvider directml } | Should -Throw '*does not know that it is the directml package*'
            { & $script:check -AppDir $script:dir } | Should -Not -Throw -Because 'the CPU package is not asked'
        }
    }
    It 'requires a package with the CUDA plugin to take cuda by default and to name that plugin' {
        Set-Content -LiteralPath (Join-Path $script:dir 'onnxruntime_providers_cuda.dll') -Value 'fixture'
        { & $script:check -AppDir $script:dir } | Should -Not -Throw
        $env:OMNI_FIXTURE_MODE = 'intree'
        { & $script:check -AppDir $script:dir } | Should -Throw '*not refused at the registration*'
        $env:OMNI_FIXTURE_MODE = 'cudaran'
        { & $script:check -AppDir $script:dir } | Should -Throw '*does not take its own device by default*'
    }
    It 'requires the model in the package before starting' {
        Remove-Item -LiteralPath (Join-Path $script:dir 'resources\models\deim_dfine_n_coco.onnx')
        $message = try { & $script:check -AppDir $script:dir; '' } catch { $_.Exception.Message }
        $message | Should -Match 'No bundled ONNX model'
    }
    It 'requires the ONNX Runtime in the package even when a host runtime is configured' {
        Remove-Item -LiteralPath (Join-Path $script:dir 'onnxruntime.dll')
        $message = try { & $script:check -AppDir $script:dir; '' } catch { $_.Exception.Message }
        $message | Should -Match 'No bundled ONNX Runtime'
    }
    It 'terminates a self-check that does not finish' {
        $env:OMNI_FIXTURE_MODE = 'hang'
        $message = try { & $script:check -AppDir $script:dir -TimeoutSeconds 1; '' } catch { $_.Exception.Message }
        $message | Should -Match 'did not finish'
    }
    It 'passes --detect-check on the photo and requires a blank image to fail it' {
        $photo = Join-Path $TestDrive 'two_cats.jpg'
        Set-Content -LiteralPath $photo -Value 'fixture'
        { & $script:check -AppDir $script:dir -DetectImage $photo } | Should -Not -Throw
    }
    It 'rejects an app that finds no cats in the photo' {
        $photo = Join-Path $TestDrive 'two_cats.jpg'
        Set-Content -LiteralPath $photo -Value 'fixture'
        $env:OMNI_FIXTURE_MODE = 'miss'
        $message = try { & $script:check -AppDir $script:dir -DetectImage $photo; '' } catch { $_.Exception.Message }
        $message | Should -Match 'fewer than two confident cats'
    }
    It 'rejects an app that detects something in a blank image' {
        $photo = Join-Path $TestDrive 'two_cats.jpg'
        Set-Content -LiteralPath $photo -Value 'fixture'
        $env:OMNI_FIXTURE_MODE = 'phantom'
        $message = try { & $script:check -AppDir $script:dir -DetectImage $photo; '' } catch { $_.Exception.Message }
        $message | Should -Match 'blank image exited 0, not 1'
    }
    It 'passes --text-check on the model and requires a missing model to fail it' {
        $tiny = New-Item -ItemType Directory -Path (Join-Path $TestDrive 'tiny') -Force
        { & $script:check -AppDir $script:dir -TextModel $tiny.FullName } | Should -Not -Throw
    }
    It 'rejects an app whose GenAI does not decode the model' {
        $tiny = New-Item -ItemType Directory -Path (Join-Path $TestDrive 'tiny') -Force
        $env:OMNI_FIXTURE_MODE = 'nodecode'
        $message = try { & $script:check -AppDir $script:dir -TextModel $tiny.FullName; '' } catch { $_.Exception.Message }
        $message | Should -Match 'did not decode defg'
    }
    It 'rejects an app that passes --text-check without a model' {
        $tiny = New-Item -ItemType Directory -Path (Join-Path $TestDrive 'tiny') -Force
        $env:OMNI_FIXTURE_MODE = 'anymodel'
        $message = try { & $script:check -AppDir $script:dir -TextModel $tiny.FullName; '' } catch { $_.Exception.Message }
        $message | Should -Match 'missing model exited 0, not 1'
    }
    It 'checks the installed MSIX path and records a failed self-check' {
        # The actual installer conditional runs against the fixture, not an installed package.
        $installer = Join-Path $PSScriptRoot '..\Test-OmniAccelerANTInstallers.ps1'
        $tokens = $null
        $errors = $null
        $ast = [Management.Automation.Language.Parser]::ParseFile($installer, [ref]$tokens, [ref]$errors)
        $errors.Count | Should -Be 0
        $conditional = @($ast.FindAll({
                    param($node)
                    $node -is [Management.Automation.Language.IfStatementAst] -and
                    $node.Clauses[0].Item1.Extent.Text -eq '$CheckOnnx' -and
                    $node.Extent.Text.Contains('the installed MSIX runs the bundled model')
                }, $true))
        $conditional.Count | Should -Be 1
        $run = [scriptblock]::Create($conditional[0].Extent.Text)
        Set-Variable -Name selfCheck -Value $script:check
        Set-Variable -Name installed -Value $script:dir
        Set-Variable -Name OrtProvider -Value 'cpu'
        Set-Variable -Name CheckOnnx -Value $true
        $script:assertionCount = 0
        $script:assertionPassed = 0
        $script:assertionFailed = 0
        $script:assertionError = ''
        function Assert-Test {
            param([string]$Name, [scriptblock]$Condition)
            $script:assertionCount++
            try {
                if (& $Condition) { $script:assertionPassed++ }
                else { $script:assertionFailed++ }
            } catch {
                $script:assertionFailed++
                $script:assertionError = $_.Exception.Message
            }
        }
        & $run
        $script:assertionCount | Should -Be 1
        $script:assertionPassed | Should -Be 1
        $env:OMNI_FIXTURE_MODE = 'fail'
        & $run
        $script:assertionCount | Should -Be 2
        $script:assertionFailed | Should -Be 1
        $script:assertionError | Should -Match 'exit code 17'
        Set-Variable -Name CheckOnnx -Value $false
        & $run
        $script:assertionCount | Should -Be 2
    }
    It 'checks the runner and installed packages before publishing candidates' {
        $root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
        $workflow = Get-Content (Join-Path $root '.github\workflows\windows-gpu-candidates.yml') -Raw
        $workflow | Should -Match "Test-OnnxSelfCheck\.ps1[^\r\n]+-OrtProvider '\$\{\{ matrix\.provider \}\}'"
        $workflow | Should -Match 'Test-OmniAccelerANTInstallers\.ps1[^\r\n]+-CheckOnnx'
        (Get-Content (Join-Path $root 'scripts\windows\Test-OmniAccelerANTInstallers.ps1') -Raw) | Should -Match 'Test-OnnxSelfCheck\.ps1'
    }
    It 'runs the model, the detect check and the text check on the installed CPU packages of both Windows lanes' {
        $root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
        foreach ($lane in 'windows-x64.yml', 'windows-arm64.yml') {
            $workflow = Get-Content (Join-Path $root ".github\workflows\$lane") -Raw
            $workflow | Should -Match 'Test-OmniAccelerANTInstallers\.ps1[^\r\n]+-CheckOnnx -DetectImage \S*two_cats\.jpg -TextModel \S+'
        }
    }
}
