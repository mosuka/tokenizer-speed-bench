#!/usr/bin/env python3
"""Segment each line of stdin with lindera's Python binding and print the
time of the segmentation loop.

    python bench.py <dictionary>

<dictionary> is the path of a built dictionary, such as the directory of
lindera's ipadic release archive. Like the Rust benches, which call
Segmenter::segment, it reads the surfaces of the tokens and not their
details: Tokenizer.tokenize_surfaces.
"""

import io
import os
import sys
import time

from lindera import Tokenizer, load_dictionary


def main():
    if len(sys.argv) != 2:
        print('usage: bench.py <dictionary>', file=sys.stderr)
        sys.exit(2)
    tokenizer = Tokenizer(load_dictionary(sys.argv[1]))

    stdin = io.TextIOWrapper(sys.stdin.buffer, encoding='utf-8', newline='\n')
    lines = [line.removesuffix('\n') for line in stdin]

    n_words = 0
    start = time.perf_counter()
    for line in lines:
        n_words += len(tokenizer.tokenize_surfaces(line))
    elapsed = time.perf_counter() - start
    print(f'Elapsed-lindera-python: {elapsed} [sec]')
    print(n_words)

    # With BENCH_TOKENS=<file>, write the tokens of every line after the timed
    # loop, one per line with an empty line after each input line, for
    # segmentation.py. The timed loop above is unchanged.
    path = os.environ.get('BENCH_TOKENS')
    if path:
        with open(path, 'w', encoding='utf-8', newline='\n') as out:
            for line in lines:
                for surface in tokenizer.tokenize_surfaces(line):
                    out.write(surface + '\n')
                out.write('\n')


if __name__ == '__main__':
    main()
