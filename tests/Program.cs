using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using GameMaker_Mobiler.Services;
using UndertaleModLib;
using UndertaleModLib.Models;

// Minimal, synthetic games exercise the actual bundled scripts without user data.
using var timeout = new CancellationTokenSource(TimeSpan.FromMinutes(5));
using var workspace = new TempDirectory();
string root = Path.Combine(workspace.Path, "中文 路径");
Directory.CreateDirectory(root);
Environment.SetEnvironmentVariable("TEMP", root);
Environment.SetEnvironmentVariable("TMP", root);

var builder = new ApkBuilder();
var service = new UtmtService();
foreach (var (major, minor, bytecode) in new[] { (1, 4, 14), (1, 4, 15), (1, 4, 16), (2, 0, 17), (2, 3, 17) })
{
    string sourceDir = Directory.CreateDirectory(Path.Combine(root, $"game-{major}-{minor}-{bytecode}")).FullName;
    string source = Path.Combine(sourceDir, "data.win");
    using (var data = UndertaleData.CreateNew())
    {
        data.GeneralInfo.Major = (uint)major;
        data.GeneralInfo.Minor = (uint)minor;
        data.GeneralInfo.BytecodeVersion = (byte)bytecode;
        // Empty bytecode-14 variable/function chunks are interpreted as YYC.
        if (bytecode == 14)
        {
            data.Variables.Add(new UndertaleVariable { Name = data.Strings.MakeString("test_variable") });
            data.Functions.Add(new UndertaleFunction { Name = data.Strings.MakeString("test_function") });
        }
        if (major == 2 && minor == 3)
        {
            // The reader infers GMS 2.3 from the SEQN chunk, not the version fields.
            var sequences = new UndertaleChunkSEQN();
            data.FORM.Chunks["SEQN"] = sequences;
            data.FORM.ChunksTypeDict[sequences.GetType()] = sequences;
        }
        using var stream = File.Create(source);
        UndertaleIO.Write(stream, data);
    }

    var version = DataWinVersionReader.Read(source);
    Require(version.IsValid && version.Major == major && version.Minor == minor && version.BytecodeVersion == bytecode,
        $"Could not round-trip GMS {major}.{minor} bytecode {bytecode}");
    string output = Path.Combine(root, "game.droid");
    await service.ModifyDataWinToPath(source, new bool[7], output, timeout.Token);
    Require(File.ReadAllBytes(source).SequenceEqual(File.ReadAllBytes(output)), "Unmodified data changed");

    bool[] options = [true, false, false, false, true, false, true];
    await service.ModifyDataWinToPath(source, options, output, timeout.Token);
    using var patched = DataWinVersionReader.ReadData(output);
    Require(patched.Code.ByName("gml_Object_mb_cont_mobile_Create_0") != null, "Missing mobile controls");
    Require(patched.EmbeddedTextures.Count > 0, "Missing imported textures");
    Console.WriteLine($"PASS  {version.DisplayVersion}");

    if (major != 2 || minor != 3 || !args.Contains("--apk")) continue;
    string template = builder.FindTemplateApk(version);
    Require(Path.GetFileName(template) == "2.3.7.apk", "Expected the highest matching template revision");
    string apk = Path.Combine(root, "测试应用.apk");
    await builder.BuildApkAsync(template, sourceDir, output, apk, "测试应用", "org.example.mobiler", "1.0",
        null, null, false, true, new Progress<(int, string)>(), timeout.Token);
    using var zip = ZipFile.OpenRead(apk);
    using var payload = zip.GetEntry("assets/game.droid")?.Open() ?? throw new InvalidDataException("Missing game.droid");
    using var bytes = new MemoryStream();
    await payload.CopyToAsync(bytes, timeout.Token);
    Require(bytes.ToArray().SequenceEqual(File.ReadAllBytes(output)), "Game data changed in APK");

    string tools = Path.GetFullPath(Path.Combine(Path.GetDirectoryName(template)!, "..", "Tools"));
    await Verify(Path.Combine(tools, "zipalign.exe"), "-c", "4", Path.GetFileName(apk));
    await Verify(Path.Combine(tools, "jre", "bin", "java.exe"), "-jar", Path.Combine(tools, "apksigner.jar"), "verify", apk);
    Require(!Directory.Exists(Path.Combine(root, "GameMaker-Mobiler", "jre")), "Unexpected Java cache");
    Console.WriteLine("PASS  APK payload, alignment and signature");
}

async Task Verify(string tool, params string[] arguments)
{
    var start = new ProcessStartInfo(tool) { WorkingDirectory = root, UseShellExecute = false, RedirectStandardOutput = true };
    foreach (var argument in arguments) start.ArgumentList.Add(argument);
    using var process = Process.Start(start) ?? throw new InvalidOperationException(tool);
    string output = await process.StandardOutput.ReadToEndAsync(timeout.Token);
    await process.WaitForExitAsync(timeout.Token);
    Require(process.ExitCode == 0, $"{tool} failed: {output}");
}

static void Require(bool condition, string error)
{
    if (!condition) throw new InvalidDataException(error);
}
