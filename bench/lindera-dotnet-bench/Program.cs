// Segments each line of stdin with lindera's .NET binding and prints the time
// of the segmentation loop.
//
//     dotnet LinderaDotnetBench.dll <dictionary>
//
// <dictionary> is the path of a built dictionary, such as the directory of
// lindera's ipadic release archive. Like the Rust benches, which call
// Segmenter::segment, it reads the surfaces of the tokens and not their
// details: Tokenizer.TokenizeSurfaces.

using System.Diagnostics;
using System.Globalization;
using System.Text;
using Lindera;

if (args.Length != 1)
{
    Console.Error.WriteLine("usage: LinderaDotnetBench <dictionary>");
    return 2;
}

using TokenizerBuilder builder = new TokenizerBuilder().SetDictionary(args[0]);
using Tokenizer tokenizer = builder.Build();

List<string> lines = new();
using (StreamReader input = new(Console.OpenStandardInput(), Encoding.UTF8))
{
    for (string? line; (line = input.ReadLine()) != null;)
    {
        lines.Add(line);
    }
}

long nWords = 0;
Stopwatch stopwatch = Stopwatch.StartNew();
foreach (string line in lines)
{
    nWords += tokenizer.TokenizeSurfaces(line).Count;
}
stopwatch.Stop();
Console.WriteLine(string.Create(CultureInfo.InvariantCulture,
    $"Elapsed-lindera-dotnet: {stopwatch.Elapsed.TotalSeconds:F9} [sec]"));
Console.WriteLine(nWords);

// With BENCH_TOKENS=<file>, write the tokens of every line after the timed
// loop, one per line with an empty line after each input line, for
// segmentation.py. The timed loop above is unchanged.
string? path = Environment.GetEnvironmentVariable("BENCH_TOKENS");
if (path != null)
{
    using StreamWriter output = new(path, false, new UTF8Encoding(false));
    output.NewLine = "\n";
    foreach (string line in lines)
    {
        foreach (SurfaceToken token in tokenizer.TokenizeSurfaces(line))
        {
            output.WriteLine(token.Surface);
        }
        output.WriteLine();
    }
}
return 0;
