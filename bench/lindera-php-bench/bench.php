<?php
// Segments each line of stdin with lindera's PHP extension and prints the
// time of the segmentation loop.
//
//     php -d extension=<path of lindera.so> bench.php <dictionary>
//
// <dictionary> is the path of a built dictionary, such as the directory of
// lindera's ipadic release archive. Like the Rust benches, which call
// Segmenter::segment, it reads the surfaces of the tokens and not their
// details: Lindera\Tokenizer::tokenizeSurfaces.

if ($argc != 2) {
    fwrite(STDERR, "usage: bench.php <dictionary>\n");
    exit(2);
}
$tokenizer = new Lindera\Tokenizer(Lindera\Dictionary::load($argv[1]));

$lines = [];
while (($line = fgets(STDIN)) !== false) {
    $lines[] = rtrim($line, "\n");
}

$n_words = 0;
$start = hrtime(true);
foreach ($lines as $line) {
    $n_words += count($tokenizer->tokenizeSurfaces($line));
}
$elapsed = (hrtime(true) - $start) / 1e9;
printf("Elapsed-lindera-php: %.9F [sec]\n", $elapsed);
echo $n_words, "\n";

// With BENCH_TOKENS=<file>, write the tokens of every line after the timed
// loop, one per line with an empty line after each input line, for
// segmentation.py. The timed loop above is unchanged.
$path = getenv('BENCH_TOKENS');
if ($path !== false && $path !== '') {
    $out = fopen($path, 'w');
    foreach ($lines as $line) {
        foreach ($tokenizer->tokenizeSurfaces($line) as $surface) {
            fwrite($out, $surface . "\n");
        }
        fwrite($out, "\n");
    }
    fclose($out);
}
