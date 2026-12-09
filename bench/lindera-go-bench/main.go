// Segments each line of stdin with lindera's Go binding and prints the time
// of the segmentation loop.
//
//	lindera-go-bench <dictionary>
//
// <dictionary> is the path of a built dictionary, such as the directory of
// lindera-ipadic-<version>.zip. Like the Rust benches, which call
// Segmenter::segment, it reads the surfaces of the tokens and not their
// details: Tokenizer.TokenizeSurfaces.
package main

import (
	"bufio"
	"fmt"
	"os"
	"time"

	"github.com/lindera/lindera/lindera-go/v7"
)

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintln(os.Stderr, "usage: lindera-go-bench <dictionary>")
		os.Exit(2)
	}
	if err := run(os.Args[1]); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func run(dictionary string) error {
	tokenizer, err := lindera.NewTokenizerBuilder().
		SetDictionary(dictionary).
		Build()
	if err != nil {
		return err
	}
	defer tokenizer.Close()

	var lines []string
	scanner := bufio.NewScanner(os.Stdin)
	scanner.Buffer(make([]byte, 1024*1024), 64*1024*1024)
	for scanner.Scan() {
		lines = append(lines, scanner.Text())
	}
	if err := scanner.Err(); err != nil {
		return err
	}

	nWords := 0
	start := time.Now()
	for _, line := range lines {
		surfaces, err := tokenizer.TokenizeSurfaces(line)
		if err != nil {
			return err
		}
		nWords += len(surfaces)
	}
	elapsed := time.Since(start)
	fmt.Printf("Elapsed-lindera-go: %.9f [sec]\n", elapsed.Seconds())
	fmt.Println(nWords)

	// With BENCH_TOKENS=<file>, write the tokens of every line after the
	// timed loop, one per line with an empty line after each input line, for
	// segmentation.py. The timed loop above is unchanged.
	if path := os.Getenv("BENCH_TOKENS"); path != "" {
		file, err := os.Create(path)
		if err != nil {
			return err
		}
		out := bufio.NewWriter(file)
		for _, line := range lines {
			surfaces, err := tokenizer.TokenizeSurfaces(line)
			if err != nil {
				return err
			}
			for _, surface := range surfaces {
				fmt.Fprintln(out, surface.Surface)
			}
			fmt.Fprintln(out)
		}
		if err := out.Flush(); err != nil {
			return err
		}
		if err := file.Close(); err != nil {
			return err
		}
	}
	return nil
}
