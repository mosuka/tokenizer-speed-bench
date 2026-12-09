package lindera_java_bench;

import dev.lindera.SurfaceToken;
import dev.lindera.Tokenizer;
import dev.lindera.TokenizerBuilder;
import java.io.BufferedReader;
import java.io.BufferedWriter;
import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;

/**
 * Segments each line of stdin with lindera's Java binding and prints the time of the
 * segmentation loop. The argument is the path of a built dictionary, such as the directory of
 * lindera's ipadic release archive. Like the Rust benches, which call Segmenter::segment, it
 * reads the surfaces of the tokens and not their details: Tokenizer.tokenizeSurfaces.
 */
public class App {
    public static void main(String[] args) throws IOException {
        if (args.length != 1) {
            System.err.println("usage: App <dictionary>");
            System.exit(2);
        }
        try (TokenizerBuilder builder = new TokenizerBuilder().setDictionary(args[0]);
                Tokenizer tokenizer = builder.build()) {
            List<String> lines = new ArrayList<String>();
            BufferedReader input =
                    new BufferedReader(new InputStreamReader(System.in, StandardCharsets.UTF_8));
            for (String line; (line = input.readLine()) != null; ) {
                lines.add(line);
            }

            long start = System.nanoTime();
            long n_words = 0;
            for (String line : lines) {
                n_words += tokenizer.tokenizeSurfaces(line).size();
            }
            long finish = System.nanoTime();
            System.out.println("Elapsed-lindera-java: " + (finish - start) / 1e9 + " [sec]");
            System.out.println(n_words);

            // With BENCH_TOKENS=<file>, write the tokens of every line after the
            // timed loop, one per line with an empty line after each input line,
            // for segmentation.py. The timed loop above is unchanged.
            String path = System.getenv("BENCH_TOKENS");
            if (path != null) {
                try (BufferedWriter out =
                        Files.newBufferedWriter(Paths.get(path), StandardCharsets.UTF_8)) {
                    for (String line : lines) {
                        for (SurfaceToken token : tokenizer.tokenizeSurfaces(line)) {
                            out.write(token.surface());
                            out.write('\n');
                        }
                        out.write('\n');
                    }
                }
            }
        }
    }
}
