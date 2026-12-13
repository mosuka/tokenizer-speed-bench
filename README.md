# Benchmarking of various tokenizers

English | [日本語](README_ja.md)

This repository contains benchmarking tools of various tokenizers.

## Overview

To perform benchmarking, you have to run the following two steps.

### Preparation

The following commands prepare resources (e.g. model data) and compile source codes.

```sh
% git submodule update --init
% ./download_resources.sh
% ./compile_all.sh
```

After the versions of the tokenizers or their resources change (for example
after `git pull`), run `./download_resources.sh` and `./compile_all.sh` again.
For each resource whose name does not hold its version (litsea's models and
corpora, lindera's dictionaries, C library and PHP extension, the Universal
Dependencies data and vibrato's dictionaries), `./download_resources.sh`
records the URL it was fetched from in `<name>.url` next to it, and fetches it
again when that URL changes or when an earlier download did not finish.

The scripts run on Linux and on macOS (the mecab-ko build and the benches of
lindera's bindings have been checked only on Linux); the results below are
measured on Linux. Install Rust and the following packages before running the
commands above. On Ubuntu, `libtool-bin` provides the `libtool` command that
`./compile_all.sh` checks for, and `time` provides the `/usr/bin/time` that
`./run_all.sh` uses to measure peak memory. The Lucene benches need Java 21 or
later. The benches of lindera's bindings need Go 1.26 or later, the .NET 10
SDK, Python 3.10 or later with `venv`, PHP 8.1 to 8.5 (the versions lindera
builds its extension for), and Ruby 3.1 or later with its headers and
libclang, since the `lindera` gem builds its extension from source with Rust.

```sh
% sudo apt install build-essential patch autoconf automake \
    libtool libtool-bin default-jdk-headless maven \
    wget unzip xz-utils time pkg-config golang-go dotnet-sdk-10.0 \
    python3-venv php-cli ruby-dev libclang-dev
```

On macOS, install Rust, a JDK (21 or later) and the Xcode Command Line Tools,
plus the following tools from Homebrew. On Windows, run the scripts in WSL.

```sh
% brew install wget autoconf automake libtool maven
```

### Measurement

To measure the speed of each tokenizer, run the following commands.
If you stop `./run_all.sh` in the middle, `./stats.py` will calculate
statistics from available results.

```sh
% ./run_all.sh | tee ./results
% ./stats.py < ./results
```

`./run_all.sh` runs every tokenizer for 1 warm-up iteration and 100 measured
iterations. Set `ITERATIONS` to measure fewer iterations for a rough comparison.

```sh
% ITERATIONS=10 ./run_all.sh | tee ./results
```

To measure how each tokenizer segments (see
[Segmentation accuracy](#segmentation-accuracy)), run the following command.
It runs every tokenizer once on the corpora above and on the gold-standard
data that `./download_resources.sh` fetches, and prints the tables.

```sh
% ./segment_all.sh | tee ./accuracy
```

## Tokenizers

The tables compare the following tokenizers. They segment text in one of
three ways:

* **Dictionary**: the tokenizer looks up the words of its dictionary in the
  sentence, puts the candidates in a lattice and picks the path of the lowest
  total cost with the Viterbi algorithm. The units are the words of the
  dictionary, so the same tokenizer segments differently with another
  dictionary.
* **Classifier**: the tokenizer decides, for each place between two
  characters, whether a word boundary is there, from the characters around
  it, with a model learned from a segmented corpus. It needs no dictionary,
  and its units are those of the corpus it learned from.
* **Rules**: the tokenizer splits at the word boundaries that a set of rules
  defines.

| Tokenizer | Written in | Kind | Method | Benchmarked languages |
| --- | --- | --- | --- | --- |
| [mecab](https://github.com/taku910/mecab) | C++ | Dictionary | Costs learned with conditional random fields (CRF) | Japanese, Korean |
| [mecab-ko](https://bitbucket.org/eunjeon/mecab-ko) | C++ | Dictionary | A fork of MeCab for Korean that raises the cost of some parts of speech after a space | Korean |
| [lindera](https://github.com/lindera/lindera) | Rust | Dictionary | Forked from kuromoji-rs; reads dictionaries of many sources; also measured through its bindings for C, Go, Java, .NET, Python, PHP and Ruby | Japanese, Korean, Chinese |
| [vibrato](https://github.com/daac-tools/vibrato) | Rust | Dictionary | A fast implementation of the Viterbi algorithm | Japanese |
| [sudachi](https://github.com/WorksApplications/Sudachi) | Java | Dictionary | Three split modes (A, B, C), all in the tables | Japanese |
| [sudachi.rs](https://github.com/WorksApplications/sudachi.rs) | Rust | Dictionary | A Rust implementation of Sudachi; all three modes in the tables | Japanese |
| [kuromoji (Atilika)](https://github.com/atilika/kuromoji) | Java | Dictionary | IPADIC bundled in the jar | Japanese |
| [kuromoji (Lucene)](https://lucene.apache.org/) | Java | Dictionary | Lucene's Japanese analysis module, IPADIC bundled | Japanese |
| [nori (Lucene)](https://lucene.apache.org/) | Java | Dictionary | Lucene's Korean analysis module, mecab-ko-dic bundled | Korean |
| [alyze](https://github.com/turbopuffer/alyze) | Rust | Dictionary, rules | Ports of Lucene's kuromoji and nori, and of smartcn (a hidden Markov model over the ICTCLAS dictionary, for simplified Chinese); a UAX #29 tokenizer (rules) | Japanese, Korean, Chinese, English |
| [jieba-rs](https://github.com/messense/jieba-rs) | Rust | Dictionary | A Rust implementation of jieba: the cost of a word comes from its frequency in the dictionary (there are no connection costs), and a hidden Markov model (HMM) segments the runs of characters that the dictionary does not cover | Chinese |
| [kytea](https://github.com/neubig/kytea) | C++ | Classifier | Pointwise prediction with SVM or logistic regression | Japanese |
| [vaporetto](https://github.com/daac-tools/vaporetto) | Rust | Classifier | Pointwise prediction; reads KyTea's models | Japanese |
| [rust-tinysegmenter](https://github.com/woxtu/rust-tinysegmenter) | Rust | Classifier | A Rust implementation of TinySegmenter, whose model is learned by boosting and splits as MeCab with IPADIC does | Japanese |
| [litsea](https://github.com/mosuka/litsea) | Rust | Classifier | AdaBoost, inspired by TinySegmenter; the two-stage models learn the boundaries and the parts of speech with an averaged perceptron | Japanese, Korean, Chinese, English, Thai, Vietnamese, Classical Chinese |

The notes under [Segmentation speed](#segmentation-speed) give the conditions
under which some tokenizers are measured: versions, settings and dictionaries.

## Segmentation speed

Measured 2026-12-12 on the following environment.

* Machine: GMKtec EVO-X2, AMD Ryzen AI MAX+ 395 (16 cores, 32 threads)
* Memory: 128 GiB, of which 2 GiB is reserved as the VRAM of the integrated
  GPU
* OS: Ubuntu 26.04.1 LTS (Linux 7.0.0-43-generic), CPU frequency governor
  `performance`
* Toolchains: rustc 1.100.1, OpenJDK 25.0.5.1, Apache Maven 3.9.12,
  gcc and g++ 15.2.0, Go 1.26.8, .NET SDK 10.0.116, Python 3.14.4,
  PHP 8.5.4 (NTS), Ruby 3.3.8

The results up to 2026-11-11 were measured on a MacBook Air (Apple M4,
macOS 27.2) with lindera 6.2.0, and those up to 2026-09-29 on another machine
(Intel Core i7-1185G7, Ubuntu 24.04) with older versions, so neither is
comparable with these.

Each tokenizer segmented its corpus 100 times (after 1 warm-up iteration,
excluded from the statistics). Speed is in characters per second; higher is
better. The tables are sorted by speed, the fastest first. Std dev is the
population standard deviation across the 100 iterations.

`litsea (*, two-stage)` performs segmentation and POS tagging together from
a single model file, via `Segmenter::with_two_stage_learner`; the other litsea
models only segment. In litsea 0.17.0, measured here, the Japanese, Chinese
and English models are new files, so their rows are not comparable with those
measured with 0.16.0 (the Chinese ones are trained on UD Chinese-GSDSimp, the
same sentences in simplified script, as well as on GSD); the Korean models are
the files of 0.16.0. 0.17.0 speeds up `segment_with_pos`, which the
two-stage rows call: the Korean two-stage row, with the same model, is 37 %
faster than with 0.16.0. 0.17.0 also adds models for Thai, Vietnamese and
Classical Chinese, which are measured on the corpora of litsea's own
benchmark, public-domain texts from Wikisource according to litsea's
documentation: `phraratchaphongsawadan.txt` (the Royal Autograph Chronicle of
Siam, with spaces between phrases, as the Thai models are trained on),
`viet_nam_phong_tuc.txt` (Việt Nam phong tục by Phan Kế Bính, 1915, with a
space between syllables, in the spelling of its transcribed edition, which
joins the syllables of some compounds with hyphens, as in `Phật-giáo`) and
`shiji.txt` (85 chapters of the Shiji by Sima Qian, with no punctuation and no
spaces, like the text of UD Classical_Chinese-Kyoto, which the Classical
Chinese models are trained on).

`lindera` loads its dictionaries from the pre-built
archives lindera publishes per release (e.g. `lindera-ipadic-7.4.2.zip`) rather
than the `embed-*` cargo features, so it also covers the `cc-cedict` (Chinese),
`jieba` (Chinese), and `ko-dic` (Korean) dictionaries in addition to `ipadic`,
`unidic`, `unidic-cwj`, `unidic-csj`, `sudachidict` and `jumandic`. Since
lindera 6.1.0, ko-dic applies mecab-ko's left-space penalty by default, and it
is measured with that default. lindera 7.0.0 segments closer to MeCab than
6.2.0 did: it skips whitespace in the lattice, carries the context across `、`
and `。` within a line, creates unknown words as MeCab does, and breaks unknown
words at `・`. Its CC-CEDICT and Jieba dictionaries are also built from updated
sources. On these corpora, the token counts change from 6.2.0 by +441
(ipadic), +166 (unidic), -6 (cc-cedict), +13,958 (jieba) and -257 (ko-dic).
lindera 7.4.0 segments these corpora exactly as 7.0.0 did: with each of the
eight dictionaries that 7.0.0 was measured with, the two write the same tokens.
lindera 7.4.2, measured here, does too: with each of the nine dictionaries of
its release, it writes the same tokens on these corpora as 7.4.0 with the
dictionaries of the 7.4.0 release.

lindera's Japanese dictionaries come from different sources. `unidic` is
UniDic 2.1.2. `unidic-cwj` and `unidic-csj` are UniDic 202512 for written
(CWJ) and spoken (CSJ) Japanese, built from NINJAL's full packages;
`unidic-cwj` is the same release as `mecab`'s `unidic-cwj-202512`, and
the two segment the corpus identically except on 4 of its 2,346 lines; on 2
of them they split only a run of hyphens differently, which the agreement
table leaves out with the other punctuation, so that it counts 2 lines. The
corpus is written Japanese, which `unidic-csj` is not made for. `sudachidict`
is SudachiDict 20260723 with its small, core and notcore lexicons (the full
edition), so its version and vocabulary differ from those that `sudachi` and
`sudachi.rs` read. lindera reads Sudachi's character definitions but does not
run Sudachi's plugins, such as input normalization, the joining of katakana
and numerals, or the A/B/C split modes.

lindera's `jumandic` is built from mecab-jumandic 7.0-20130310, the JUMAN
dictionary for MeCab, as MeCab's repository holds it, and `mecab` reads the
same sources. Six lines of their `AuxV.csv` end in the middle of a UTF-8
character. lindera leaves out the lines that are not valid UTF-8, and
`compile_all.sh` removes them from a copy of the sources before MeCab compiles
the dictionary, so that the two read the same words; with them, MeCab outputs
tokens that split a character on 2 lines of the corpus. The two then segment
the corpus identically except on 25 of its 2,346 lines. On 24 of them they
split only punctuation differently (`。——` as one token or two, and runs of
hyphens), which the agreement table leaves out, so that it counts 1 line,
where MeCab splits the first five letters off a long Latin word one by one.

The rows `lindera (C)`, `lindera (Go)`, `lindera (Java)`, `lindera (.NET)`,
`lindera (Python)`, `lindera (PHP)` and `lindera (Ruby)` run lindera 7.4.2
through its bindings, with the dictionary of the `lindera` `ipadic` row: the C
API from lindera's release archive, which the Go module links statically, the
Maven package `dev.lindera:lindera`, the NuGet package `Lindera`, the PyPI
package `lindera`, the PHP extension from lindera's release, and the RubyGems
package `lindera`, which builds its extension from source. The bindings for C,
Go, Java and .NET are experimental in 7.4.2. Each bench calls
`tokenize_surfaces` (`tokenizeSurfaces` in PHP) once per line, which returns
the surfaces of the tokens without reading their details (parts of speech,
readings), as the Rust row, which calls `Segmenter::segment`, does not read
them either; the difference from the Rust row is thus the cost of the binding,
such as passing the text and the tokens between the languages. In the
Japanese table, `lindera (C)` is as fast as the Rust row (the difference is
within the standard deviation of both), and the other bindings are 8 % (Go)
to 38 % (Java) slower. The bindings segment exactly as the Rust crate does:
their agreement table shows it, and the UD tables leave them out.

`mecab` and `mecab-ko` also read mecab-ko-dic 2.1.1-20180720, the release
lindera's `ko-dic` is built from. mecab-ko 0.996-ko-0.9.2 is MeCab modified
for Korean. mecab-ko-dic's `dicrc` sets `left-space-penalty-factor`, which
raises the connection cost of parts of speech such as particles when a space
precedes them, and only mecab-ko reads it. mecab-ko therefore segments the
corpus exactly as lindera's `ko-dic` does, while the original MeCab segments
329 of its 3,967 lines differently. `download_resources.sh` fetches mecab-ko's
release archive and checks its SHA-256, and `compile_all.sh` builds it and
compiles the dictionary once with mecab-ko's `mecab-dict-index`; the original
MeCab's `mecab-dict-index` writes the same files.

`mecab` is measured with two UniDic releases: `unidic-cwj-3.1.1`, the same
dictionary as `vibrato`'s UniDic (every pre-built UniDic cwj dictionary vibrato
distributes is 3.1.1), and `unidic-cwj-202512`, the latest UniDic release. `sudachi`
and `sudachi.rs` read the same SudachiDict v20261015 core dictionary in the V1
binary format, the only format Sudachi 0.8.2 and sudachi.rs 0.7.0 read;
sudachi.rs 0.7 also changed parts of its analysis to match the Java version.
Both are measured in each of Sudachi's three split modes: A gives the
shortest units, C the longest (named entities) and B units in between, as
選挙 / 管理 / 委員 / 会, 選挙 / 管理 / 委員会 and 選挙管理委員会. The mode is an
argument of the bench, so every mode runs the same executable with the same
dictionary; in modes A and B, sudachi.rs also reads the dictionary's split
information to split the words of the path it chose, and was 5 to 6 % slower
than in mode C, while the Java version's modes differ by less than 1 %.
`vibrato` is built with a plain `cargo build --release`, like the other Rust
tokenizers. The KyTea model `jp-0.4.7-5.mod`, used by `kytea` and `vaporetto`,
is no longer served at its original URL, so `download_resources.sh` fetches
the Wayback Machine's copy and checks its SHA-256.

`alyze` is turbopuffer's text analysis library. Its kuromoji, nori and smartcn
analyzers are ports of the Lucene analyzers Elasticsearch uses, and the bench
calls their tokenizers (`tokenize`), not the Elasticsearch filter chain
(`analyze`). kuromoji runs in `Mode::Normal` and nori with
`DecompoundMode::None`, so that, like `lindera`, `mecab` and `vibrato`,
they do not decompound (alyze's defaults are `Mode::Search` and
`DecompoundMode::Discard`). Both keep the default
`discard_punctuation: true`; smartcn always emits punctuation tokens. The
alyze bench reuses its token buffer across lines, as alyze intends, while
lindera's `Segmenter::segment` allocates per call; on the other hand, alyze's
kuromoji and nori fill in the part of speech, reading and so on of every token,
while lindera reads token details lazily. `alyze (UAX #29)` is alyze's
rule-based word segmenter (a DFA, with no dictionary); it reports every span
between word boundaries, and the bench counts the word-like ones. On English it
is a baseline, not a like-for-like comparison with litsea's learned
segmenter.

`jieba-rs` 0.12.0 is a Rust implementation of jieba. The bench calls `cut`
with the HMM on, as jieba's `cut` does by default; `cut_all` and
`cut_for_search`, which output overlapping words for search indexes, are not
measured. jieba-rs is measured with two dictionaries: `dict.txt`, jieba's
default dictionary (349,045 words in simplified script), which jieba-rs
embeds, and `dict.txt.big` of jieba v0.42.1, which jieba offers for
traditional Chinese, the script of the corpus and of UD_Chinese-PUD: it holds
all but one of the words of `dict.txt` and 234,409 more, such as their
traditional forms (們 appears in 63 of its words, and in 1 of those of
`dict.txt`). `download_resources.sh` fetches `dict.txt.big` and checks its
SHA-256, and the bench reads it with `Jieba::with_dict`. jieba-rs keeps its
embedded dictionary in a layout made for it, and reads any other dictionary
into a generic layout. In a separate program, 20 alternating runs that each
timed the first loop over the corpus, as the bench does, took (medians) 1.78
times as long with `dict.txt.big` as with the embedded dictionary, and 1.47
times as long with `dict.txt` read by `Jieba::with_dict`, which writes the same
tokens as the embedded one: most of the difference between the two rows comes
from the layout. In the later loops of the same runs, `dict.txt.big` was no
slower than `dict.txt` read the same way. Without the HMM, the embedded
dictionary splits the traditional words it does not have into single
characters (將相 into 將 and 相), so that setting is not measured.

`kuromoji (Atilika)` is Atilika's Kuromoji
(`com.atilika.kuromoji:kuromoji-ipadic` 0.9.0) with the IPADIC its jar
bundles; the bench calls `new Tokenizer()`, and its tokens include
punctuation. `kuromoji (Lucene)` and `nori (Lucene)` are the Japanese and
Korean tokenizers of Apache Lucene 10.6.0 (`lucene-analysis-kuromoji` and
`lucene-analysis-nori`), whose jars bundle mecab-ipadic-2.7.0-20070801 and
mecab-ko-dic-2.1.1-20180720. They run with `JapaneseTokenizer.Mode.NORMAL`
and `KoreanTokenizer.DecompoundMode.NONE` instead of Lucene's defaults
(`SEARCH` and `DISCARD`), and discard punctuation: the same options as
alyze, with which Lucene and alyze segment both corpora identically. Each
bench reuses one tokenizer for every line, as Lucene intends.

Dictionary / Model Size is the on-disk size of the dictionary/model file(s)
each tokenizer actually opens at runtime, not its runtime memory usage; the
opened files were logged with `strace`. The column excludes small
configuration files (MeCab's `mecabrc` and `dicrc`, lindera's `metadata.json`
and the like) and non-runtime data some distributions bundle alongside the
dictionary (e.g. the raw CSV lexicon
source, evaluation sets, license files, and the compile/training-only
`model.bin` and `*.def` sources shipped in the MeCab dictionary directories
besides the compiled `sys.dic`/`matrix.bin`/`char.bin`/`unk.dic` the tagger
itself opens; the dictionaries in jars are measured from their extracted
entries rather than the compressed `.jar`, the `.bin` files for
`kuromoji (Atilika)` and the `.dat` files for Lucene; vibrato's
`system.dic.zst` is
measured decompressed, matching what it actually holds in memory). For the
tokenizers that embed their dictionary in the executable, it is the size of
the embedded data: vaporetto's predictor, which its build script converts from
the KyTea model, and alyze's dictionary files, which its build script
downloads from alyze's GitHub release and checks against a SHA-256 (the
archive without licenses and notices), and jieba-rs's `dict.txt` and HMM model
(`hmm.model` of `jieba-macros`, which a macro turns into tables when jieba-rs
compiles). The `dict.txt.big` row of jieba-rs counts that file, which the
bench opens, and the embedded HMM model. 1 MB is 1,048,576 bytes. Peak Memory is
the maximum resident set size (RSS) of the whole benchmark process, measured
with GNU time (`/usr/bin/time -v`) around each iteration; it therefore includes
dictionary loading, not just the segmentation loop that Speed measures. Every
engine is measured this way, including the five Java ones, which `run_all.sh`
launches directly with `java -cp` rather than through `mvn exec:java` so that
Maven's own footprint is not counted against them.

Peak Memory is the physical memory the process occupied, not the memory it
allocated, so it does not mean the same thing for every tokenizer. RSS counts
the pages of mapped files that the process touched: the tokenizers that read
their dictionary with `mmap` (lindera, for example) or embed it in the
executable (alyze and vaporetto) include the dictionary pages they read, which
are page cache that other processes can share and that the kernel can reclaim
under memory pressure. The tokenizers in Java include the JVM's own memory and
a garbage-collected heap whose size depends on the collector's settings and
behavior. Likewise, the rows of lindera's bindings for Java, .NET, Python, PHP
and Ruby include the memory of their runtime or interpreter. Compare this
column across tokenizers with these differences in mind.

### Japanese (`wagahaiwa_nekodearu.txt`, 372,573 characters)

| Tokenizer | Version | Dictionary / Model | Dictionary / Model Size | Speed [chars/sec] | Std dev | Peak Memory |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| vaporetto | 0.7.0 | kytea jp-0.4.7-5.mod | 80.6 MB | 24,301,938 | 1,487,095 | 188.7 MB |
| litsea (japanese) | 0.17.0 | japanese.model | 2.3 MB | 17,038,497 | 966,197 | 22.6 MB |
| litsea (japanese, two-stage) | 0.17.0 | japanese_pos.model | 7.8 MB | 9,313,473 | 437,846 | 61.4 MB |
| vibrato | 0.5.3 | ipadic-mecab-2.7.0 | 45.6 MB | 7,452,272 | 505,410 | 68.7 MB |
| lindera (C) | 7.4.2 | ipadic | 45.3 MB | 6,541,739 | 411,524 | 20.6 MB |
| lindera | 7.4.2 | ipadic | 45.3 MB | 6,531,103 | 450,670 | 18.4 MB |
| mecab | thirdparty submodule | ipadic 2.7.0 | 50.5 MB | 6,256,437 | 387,919 | 33.6 MB |
| lindera (Go) | 7.4.2 | ipadic | 45.3 MB | 6,031,468 | 490,519 | 27.4 MB |
| lindera (PHP) | 7.4.2 | ipadic | 45.3 MB | 5,930,570 | 363,266 | 38.1 MB |
| lindera (Python) | 7.4.2 | ipadic | 45.3 MB | 5,913,566 | 376,842 | 29.6 MB |
| lindera (Ruby) | 7.4.2 | ipadic | 45.3 MB | 5,016,058 | 267,968 | 39.0 MB |
| lindera (.NET) | 7.4.2 | ipadic | 45.3 MB | 4,639,441 | 236,981 | 61.5 MB |
| lindera | 7.4.2 | unidic | 189.9 MB | 4,558,205 | 294,497 | 90.9 MB |
| alyze (kuromoji) | 0.2.0 | ipadic (embedded) | 12.5 MB | 4,405,850 | 218,455 | 17.9 MB |
| lindera (Java) | 7.4.2 | ipadic | 45.3 MB | 4,028,610 | 249,441 | 157.2 MB |
| lindera | 7.4.2 | sudachidict | 564.9 MB | 3,622,132 | 260,137 | 155.1 MB |
| vibrato | 0.5.3 | unidic-cwj-3.1.1 | 684.2 MB | 3,540,340 | 231,108 | 723.2 MB |
| lindera | 7.4.2 | jumandic | 124.8 MB | 3,447,851 | 200,342 | 32.0 MB |
| mecab | thirdparty submodule | jumandic 7.0-20130310 | 137.0 MB | 3,070,184 | 160,540 | 65.5 MB |
| rust-tinysegmenter | 0.1.1 | - | - | 2,696,898 | 81,257 | 3.9 MB |
| kuromoji (Lucene) | 10.6.0 | ipadic (bundled) | 8.7 MB | 2,468,865 | 115,562 | 111.1 MB |
| kytea | thirdparty submodule | jp-0.4.7-5.mod | 122.3 MB | 2,423,604 | 109,155 | 736.2 MB |
| mecab | thirdparty submodule | unidic-cwj-3.1.1 | 691.0 MB | 2,248,838 | 168,071 | 371.4 MB |
| lindera | 7.4.2 | unidic-csj | 1,264.6 MB | 2,169,912 | 166,549 | 1,029.9 MB |
| lindera | 7.4.2 | unidic-cwj | 1,244.3 MB | 2,149,741 | 156,938 | 1,009.6 MB |
| kuromoji (Atilika) | kuromoji-ipadic 0.9.0 | ipadic (bundled) | 31.9 MB | 2,144,181 | 99,946 | 340.7 MB |
| sudachi.rs (mode C) | git tag `v0.7.0` | sudachi-dictionary-20261015-core | 192.9 MB | 1,683,700 | 103,300 | 175.9 MB |
| sudachi.rs (mode B) | git tag `v0.7.0` | sudachi-dictionary-20261015-core | 192.9 MB | 1,596,000 | 77,993 | 178.4 MB |
| sudachi.rs (mode A) | git tag `v0.7.0` | sudachi-dictionary-20261015-core | 192.9 MB | 1,575,250 | 96,217 | 178.5 MB |
| vibrato | 0.5.3 | unidic-cwj-3.1.1+compact-dual | 286.4 MB | 1,469,344 | 62,800 | 325.8 MB |
| mecab | thirdparty submodule | unidic-cwj-202512 | 1,252.8 MB | 1,428,703 | 100,650 | 485.0 MB |
| sudachi (mode C) | 0.8.2 | sudachi-dictionary-20261015-core | 192.9 MB | 767,520 | 33,828 | 566.0 MB |
| sudachi (mode B) | 0.8.2 | sudachi-dictionary-20261015-core | 192.9 MB | 765,427 | 32,003 | 566.5 MB |
| sudachi (mode A) | 0.8.2 | sudachi-dictionary-20261015-core | 192.9 MB | 760,865 | 32,696 | 568.3 MB |

### Korean (`mujeong.txt`, 320,850 characters)

| Tokenizer | Version | Dictionary / Model | Dictionary / Model Size | Speed [chars/sec] | Std dev | Peak Memory |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| litsea (korean) | 0.17.0 | korean.model | 0.1 MB | 25,802,613 | 1,466,282 | 4.2 MB |
| litsea (korean, two-stage) | 0.17.0 | korean_pos.model | 3.9 MB | 10,381,415 | 427,997 | 32.7 MB |
| mecab | thirdparty submodule | mecab-ko-dic 2.1.1-20180720 | 96.7 MB | 3,518,208 | 176,061 | 70.2 MB |
| lindera | 7.4.2 | ko-dic | 81.6 MB | 3,434,720 | 195,618 | 83.7 MB |
| alyze (nori) | 0.2.0 | mecab-ko-dic (embedded) | 43.2 MB | 2,532,907 | 109,634 | 47.9 MB |
| mecab-ko | 0.996-ko-0.9.2 | mecab-ko-dic 2.1.1-20180720 | 96.7 MB | 1,600,837 | 116,699 | 70.2 MB |
| nori (Lucene) | 10.6.0 | mecab-ko-dic (bundled) | 23.9 MB | 1,281,120 | 58,230 | 157.8 MB |

### Chinese (`rulin_waishi.txt`, 328,153 characters)

| Tokenizer | Version | Dictionary / Model | Dictionary / Model Size | Speed [chars/sec] | Std dev | Peak Memory |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| jieba-rs | 0.12.0 | dict.txt (embedded) | 5.3 MB | 43,856,941 | 1,982,356 | 44.0 MB |
| jieba-rs | 0.12.0 | dict.txt.big | 8.7 MB | 24,369,722 | 1,404,733 | 64.2 MB |
| litsea (chinese) | 0.17.0 | chinese.model | 2.2 MB | 19,698,972 | 1,030,495 | 20.9 MB |
| lindera | 7.4.2 | cc-cedict | 22.1 MB | 14,012,281 | 1,023,803 | 9.8 MB |
| lindera | 7.4.2 | jieba | 49.0 MB | 10,092,631 | 894,550 | 22.4 MB |
| litsea (chinese, two-stage) | 0.17.0 | chinese_pos.model | 11.4 MB | 8,358,399 | 250,211 | 88.9 MB |
| alyze (smartcn) | 0.2.0 | smartcn (embedded) | 4.5 MB | 5,108,592 | 281,409 | 22.0 MB |

### English (`pride_and_prejudice.txt`, 677,531 characters)

| Tokenizer | Version | Dictionary / Model | Dictionary / Model Size | Speed [chars/sec] | Std dev | Peak Memory |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| alyze (UAX #29) | 0.2.0 | - | - | 308,471,189 | 26,715,744 | 3.0 MB |
| litsea (english) | 0.17.0 | english.model | 0.3 MB | 27,671,518 | 1,513,904 | 5.7 MB |
| litsea (english, two-stage) | 0.17.0 | english_pos.model | 3.2 MB | 16,459,306 | 779,591 | 26.3 MB |

### Thai (`phraratchaphongsawadan.txt`, 333,568 characters)

| Tokenizer | Version | Dictionary / Model | Dictionary / Model Size | Speed [chars/sec] | Std dev | Peak Memory |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| litsea (thai) | 0.17.0 | thai.model | 1.1 MB | 20,803,509 | 1,155,940 | 12.1 MB |
| litsea (thai, two-stage) | 0.17.0 | thai_pos.model | 4.1 MB | 11,388,728 | 561,080 | 27.9 MB |

### Vietnamese (`viet_nam_phong_tuc.txt`, 528,883 characters)

| Tokenizer | Version | Dictionary / Model | Dictionary / Model Size | Speed [chars/sec] | Std dev | Peak Memory |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| litsea (vietnamese) | 0.17.0 | vietnamese.model | 0.7 MB | 15,266,542 | 727,183 | 8.4 MB |
| litsea (vietnamese, two-stage) | 0.17.0 | vietnamese_pos.model | 2.3 MB | 10,423,947 | 398,427 | 16.6 MB |

### Classical Chinese (`shiji.txt`, 329,415 characters)

| Tokenizer | Version | Dictionary / Model | Dictionary / Model Size | Speed [chars/sec] | Std dev | Peak Memory |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| litsea (classical chinese) | 0.17.0 | classical_chinese.model | 1.1 MB | 21,664,643 | 1,187,039 | 11.7 MB |
| litsea (classical chinese, two-stage) | 0.17.0 | classical_chinese_pos.model | 5.6 MB | 7,448,783 | 323,685 | 44.9 MB |

These numbers depend heavily on the measurement environment (CPU, memory
bandwidth, OS scheduler, JIT/JVM warm-up) and should only be used to compare
tokenizers measured together on the same run, not as absolute benchmarks.
Reproduce with `./run_all.sh | tee ./results` and `./stats.py < ./results`
as described above.

## Segmentation accuracy

Measured 2026-12-12 on the machine above with `./segment_all.sh`. Every
tokenizer segments with the same executable and options as in the speed tables:
run with `BENCH_TOKENS=<file>`, each bench segments its input a second time
after the timed loop and writes the tokens, and `segmentation.py` scores them.

In this section, "tokenizer" means one row of the tables, that is, the
combination of a tokenizer, its dictionary or model, and settings such as the
split mode.

A token counts as correct when it covers exactly the same characters as a
token of the other side. Precision is over the tokens of the tokenizer, and
recall over the tokens of the reference or the gold data. Before scoring,
tokens whose first character is whitespace, punctuation, a symbol or a control
character are dropped from both sides, as Lucene's kuromoji and nori discard
punctuation, so that the tokenizers that discard punctuation can be compared
with those that keep it. Percentages have two decimals, and only an exact match
is shown as 100.00: a share below 100 % that would round up to it is shown as
99.99.

### How to read the metrics

This section explains the metrics with one sentence, for readers who are
new to them; the sections below define them precisely.

**The units of the gold data.** Dictionaries split Japanese into words in
different ways, and none of them is the one right way. The Japanese gold data
splits each sentence into units of three sizes, each unit being made of whole
units of the smaller sizes. For 国際連合で猫を見た。 ("I saw a cat at the
United Nations"):

| Unit | Split | What it is |
| --- | --- | --- |
| Short units | 国際 / 連合 / で / 猫 / を / 見 / た / 。 | the smallest units |
| Long units | 国際連合 / で / 猫 / を / 見 / た / 。 | compounds joined into one unit |
| Bunsetsu | 国際連合で / 猫を / 見た。 | phrases: a content word with the particles after it |

Dictionaries that split into short units (UniDic) and dictionaries that split
into longer units (IPADIC, Sudachi in mode C) both split somewhere in this
range. The Korean tables read the same way, with morphemes as the small units
and eojeols (the space-separated words) as the large ones.

**F1 of a unit.** How closely a tokenizer follows the units of one size.
Precision is the share of its tokens that are exactly such units (how accurate
its output is), and recall the share of these units that it outputs (how little
it misses); F1 combines the two and is high only when both are. A tokenizer
that splits 国際連合 / で / 猫 / を / 見 / た scores 76.9 % on short units, as
国際連合 is not a short unit (国際 and 連合 are), and 100 % on long units. The
F1 thus depends on which standard a dictionary follows, and a low F1 is not
always an error.

**Boundaries.** A boundary is a place between two words. By the gold data,
the places between two characters are of three kinds:

| Kind | Where | In the sentence above |
| --- | --- | --- |
| Must cut | at a long-unit boundary | 国際連合 / で / 猫 / を / 見 / た / 。 |
| May cut | at a short-unit boundary inside a long unit | 国際 / 連合 |
| Must not cut | inside a short unit | 国 / 際, 連 / 合 |

Dictionaries differ at the places where a tokenizer may cut (国際連合 as one
word or as two), so cutting or not cutting there lowers no boundary metric.
Each metric goes through places one by one:

| Metric | Of these places | The share | Drops when the tokenizer |
| --- | --- | --- | --- |
| Boundary precision (short units) | where the tokenizer cuts | that are places where it must or may cut | cuts inside a short unit |
| Boundary recall (long units) | where it must cut | where it cuts | joins two long units |
| Boundary recall (bunsetsu) | the bunsetsu boundaries, which are among them | where it cuts | joins two bunsetsu |

A tokenizer that splits 国際 / 連 / 合 / で / 猫 / を / 見 / た / 。 cuts at 8
places and 7 of them are right, so its boundary precision is 87.5 %:

| Where the tokenizer cuts | 国際 / 連 | 連 / 合 | 合 / で | で / 猫 | 猫 / を | を / 見 | 見 / た | た / 。 |
| --- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| Must or may it cut there? | yes | **no** | yes | yes | yes | yes | yes | yes |

A tokenizer that splits 国際連合で猫 / を / 見た / 。 cuts at 3 of the 6 places
where it must, so its boundary recall is 50 % for long units. Two of the 6 are
bunsetsu boundaries, and it cuts at 1 of them, so it is 50 % for bunsetsu too:

| Where it must cut | 国際連合 / で | で / 猫 (bunsetsu) | 猫 / を | を / 見 (bunsetsu) | 見 / た | た / 。 |
| --- | :---: | :---: | :---: | :---: | :---: | :---: |
| Does the tokenizer cut there? | **no** | **no** | yes | yes | **no** | yes |

Four ways to split the sentence, scored by `segmentation.py` (%):

| Split | F1, short units | Boundary precision (short units) | F1, long units | Boundary recall (long units) | Boundary recall (bunsetsu) |
| --- | ---: | ---: | ---: | ---: | ---: |
| A: 国際 / 連合 / で / 猫 / を / 見 / た / 。 | 100.0 | 100.0 | 76.9 | 100.0 | 100.0 |
| B: 国際連合 / で / 猫 / を / 見 / た / 。 | 76.9 | 100.0 | 100.0 | 100.0 | 100.0 |
| C: 国際 / 連 / 合 / で / 猫 / を / 見 / た / 。 | 80.0 | 87.5 | 71.4 | 100.0 | 100.0 |
| D: 国際連合で猫 / を / 見た / 。 | 20.0 | 100.0 | 22.2 | 50.0 | 50.0 |

* A follows short units and B long units: their F1 differ with the standard,
  but both cut everywhere they must and nowhere they must not, so both split
  correctly.
* C cuts inside 連合, where it must not, so its boundary precision drops. In
  the tables below, `kytea` scores 91 % there, as it cuts い / る.
* D cuts nowhere it must not, so its boundary precision is 100 %, but it
  misses half of the places where it must cut.

When the boundary precision (short units) and the boundary recall (long
units) are both close to 100 %, the tokenizer splits correctly somewhere
between short and long units, whatever the standard of its dictionary: these
two compare dictionaries fairly. The two F1 show which standard a tokenizer is
close to. In Korean, the eojeol boundaries are the places where a tokenizer
must cut, and the morpheme boundaries inside an eojeol those where it may.

"Must" and "must not" are by UD's standard. A dictionary can list as one word
what UD splits: IPADIC lists その他 and 役に立つ, and `lindera`'s `sudachidict`
法の支配. Not cutting inside them lowers the boundary recall, but is not an
error by the standard of the dictionary.

**Agreement F1.** The F1 against the output of the reference implementation
of the same dictionary (MeCab, for example) instead of the gold data: 100 %
means that the two split the same way. "Lines that differ" counts the lines
of the speed corpus where any split differs. Agreement shows how faithfully
an implementation reproduces the reference, not whether the split is right.

### Agreement with the reference implementation

The tokenizers that read the same dictionary or model are compared with a
reference implementation of it, on the corpora of the speed tables. Agreement
shows how closely an implementation reproduces the reference, not whether its
segmentation is right. `kuromoji (Lucene)` and `alyze (kuromoji)` write the
same tokens, as do `nori (Lucene)` and `alyze (nori)`, and `lindera` with
`ko-dic` and `mecab-ko`. `lindera`'s `ipadic` is built from
`mecab-ipadic-2.7.0-20250920`, a later archive of the IPADIC version that
`mecab` reads (2.7.0-20070801); vibrato's release notes say that its
`ipadic-mecab-2.7.0` is built from IPADIC v2.7.0. `lindera`'s `sudachidict` is
not compared with `sudachi`: it is SudachiDict 20260723 with the small, core
and notcore lexicons and runs without Sudachi's split modes, while `sudachi`
reads the 20261015 core dictionary in each split mode. `sudachi.rs` is
compared with `sudachi` in the same mode. `lindera`'s `jumandic` is compared
with `mecab`, which reads mecab-jumandic built from the same sources, and
lindera's bindings with the `lindera` `ipadic` row, whose Rust code and
dictionary they use. The tables are sorted by the agreement F1, the highest
first.

#### IPADIC (reference: mecab, ipadic 2.7.0)

| Tokenizer | Dictionary / Model | Agreement F1 [%] | Lines that differ |
| --- | --- | ---: | ---: |
| vibrato | ipadic-mecab-2.7.0 | 99.99 | 1 of 2,346 |
| lindera | ipadic | 99.96 | 30 of 2,346 |
| kuromoji (Lucene) | ipadic (bundled) | 99.41 | 398 of 2,346 |
| alyze (kuromoji) | ipadic (embedded) | 99.41 | 398 of 2,346 |
| kuromoji (Atilika) | ipadic (bundled) | 99.34 | 426 of 2,346 |

#### UniDic CWJ 3.1.1 (reference: mecab, unidic-cwj-3.1.1)

| Tokenizer | Dictionary / Model | Agreement F1 [%] | Lines that differ |
| --- | --- | ---: | ---: |
| vibrato | unidic-cwj-3.1.1 | 99.98 | 6 of 2,346 |
| vibrato | unidic-cwj-3.1.1+compact-dual | 99.97 | 15 of 2,346 |

#### UniDic CWJ 202512 (reference: mecab, unidic-cwj-202512)

| Tokenizer | Dictionary / Model | Agreement F1 [%] | Lines that differ |
| --- | --- | ---: | ---: |
| lindera | unidic-cwj | 99.99 | 2 of 2,346 |

#### JUMAN dictionary 7.0-20130310 (reference: mecab, jumandic 7.0-20130310)

| Tokenizer | Dictionary / Model | Agreement F1 [%] | Lines that differ |
| --- | --- | ---: | ---: |
| lindera | jumandic | 99.99 | 1 of 2,346 |

#### mecab-ko-dic 2.1.1 (reference: mecab-ko, mecab-ko-dic 2.1.1-20180720)

| Tokenizer | Dictionary / Model | Agreement F1 [%] | Lines that differ |
| --- | --- | ---: | ---: |
| lindera | ko-dic | 100.00 | 0 of 3,967 |
| nori (Lucene) | mecab-ko-dic (bundled) | 99.80 | 132 of 3,967 |
| alyze (nori) | mecab-ko-dic (embedded) | 99.80 | 132 of 3,967 |
| mecab | mecab-ko-dic 2.1.1-20180720 | 99.50 | 329 of 3,967 |

#### SudachiDict 20261015 core, mode A (reference: sudachi (mode A), sudachi-dictionary-20261015-core)

| Tokenizer | Dictionary / Model | Agreement F1 [%] | Lines that differ |
| --- | --- | ---: | ---: |
| sudachi.rs (mode A) | sudachi-dictionary-20261015-core | 99.73 | 192 of 2,346 |

#### SudachiDict 20261015 core, mode B (reference: sudachi (mode B), sudachi-dictionary-20261015-core)

| Tokenizer | Dictionary / Model | Agreement F1 [%] | Lines that differ |
| --- | --- | ---: | ---: |
| sudachi.rs (mode B) | sudachi-dictionary-20261015-core | 99.73 | 192 of 2,346 |

#### SudachiDict 20261015 core, mode C (reference: sudachi (mode C), sudachi-dictionary-20261015-core)

| Tokenizer | Dictionary / Model | Agreement F1 [%] | Lines that differ |
| --- | --- | ---: | ---: |
| sudachi.rs (mode C) | sudachi-dictionary-20261015-core | 99.73 | 192 of 2,346 |

#### KyTea model jp-0.4.7-5 (reference: kytea, jp-0.4.7-5.mod)

| Tokenizer | Dictionary / Model | Agreement F1 [%] | Lines that differ |
| --- | --- | ---: | ---: |
| vaporetto | kytea jp-0.4.7-5.mod | 99.96 | 47 of 2,346 |

#### lindera bindings, IPADIC (reference: lindera, ipadic)

| Tokenizer | Dictionary / Model | Agreement F1 [%] | Lines that differ |
| --- | --- | ---: | ---: |
| lindera (C) | ipadic | 100.00 | 0 of 2,346 |
| lindera (Go) | ipadic | 100.00 | 0 of 2,346 |
| lindera (Java) | ipadic | 100.00 | 0 of 2,346 |
| lindera (.NET) | ipadic | 100.00 | 0 of 2,346 |
| lindera (Python) | ipadic | 100.00 | 0 of 2,346 |
| lindera (PHP) | ipadic | 100.00 | 0 of 2,346 |
| lindera (Ruby) | ipadic | 100.00 | 0 of 2,346 |

### Accuracy against Universal Dependencies

The gold data are treebanks of [Universal Dependencies](https://universaldependencies.org/)
(UD), release r2.19: the test sets of the parallel treebanks
[UD_Japanese-PUD](https://github.com/UniversalDependencies/UD_Japanese-PUD),
[UD_Chinese-PUD](https://github.com/UniversalDependencies/UD_Chinese-PUD),
[UD_English-PUD](https://github.com/UniversalDependencies/UD_English-PUD) and
[UD_Thai-PUD](https://github.com/UniversalDependencies/UD_Thai-PUD)
(1,000 sentences each, from news and Wikipedia, CC BY-SA 3.0), the test
set of [UD_Korean-Kaist](https://github.com/UniversalDependencies/UD_Korean-Kaist)
(2,287 sentences of news, fiction and academic text, CC BY-SA 4.0), and the
test sets of
[UD_Vietnamese-TueCL](https://github.com/UniversalDependencies/UD_Vietnamese-TueCL)
(100 sentences of subtitles, talks and educational videos from OPUS, CC BY-SA
4.0) and
[UD_Classical_Chinese-TueCL](https://github.com/UniversalDependencies/UD_Classical_Chinese-TueCL)
(100 sentences, the 逍遙遊 chapter of the Zhuangzi, CC BY-SA 4.0).
`./download_resources.sh` fetches them; they are not part of this repository.
None of them is in the training data of litsea's models (UD Japanese-GSD,
Korean-GSD, Chinese-GSD and GSDSimp, English-EWT, Thai-TUD, Vietnamese-VTB and
Classical_Chinese-Kyoto) or of lindera's jieba dictionary (UD Chinese-GSD and
GSDSimp). litsea's documentation reports scores on UD_Vietnamese-TueCL, and
compares on it the Vietnamese models trained with and without the dev split
of VTB.

UD's units are syntactic words, and UD leaves the details of word
segmentation to the documentation of each language (see UD's
[tokenization guidelines](https://universaldependencies.org/u/overview/tokenization.html)).
Every tokenizer is scored against the layers that the UD data of its language
annotates, so that tokenizers that segment by different standards are read
against the same data. The layers of Japanese (short units, long units,
bunsetsu) and Korean (morphemes, eojeols) run from fine to coarse, each unit of
a layer being made of whole units of the finer ones. They are scored by their
units and by their boundaries:

* F1 of the units: how closely the tokenizer follows the standard of the layer.
  A tokenizer that follows another standard scores low on it; the notes say
  which tokenizers follow which standard.
* Boundary precision of the finest layer: the share of the tokenizer's cuts
  (the edges of its tokens inside the sentence) that are boundaries of the
  layer. It is low when the tokenizer splits inside the units.
* Boundary recall of a coarser layer: the share of the layer's boundaries that
  no token of the tokenizer crosses. It is low when the tokenizer joins units
  across them. It looks at the tokens that cross a boundary, not at the edges
  of tokens, so a tokenizer that drops punctuation loses no boundary next to
  it.

Usually, boundary precision and recall are both taken against the same
segmentation; precision against the finest layer with recall against a
coarser one is a combination made for this comparison. A tokenizer whose cuts
are all short-unit boundaries and that cuts at every long-unit boundary
segments somewhere between short and long units, whatever its standard. The
boundary precision of the coarser layers is not given, nor the F1 of bunsetsu:
every tokenizer splits finer than these layers, so these numbers would show how
finely a tokenizer splits, not its errors. Chinese, Thai, Vietnamese and
Classical Chinese, with one layer, and English, with words and tokens, are
given precision, recall and F1 of UD's words.

The tables are sorted by the F1 of the first layer (short units, morphemes or
words), the highest first: this is the order of how closely the tokenizers
follow the standard of that layer, not a ranking of how good they are. To
compare the Japanese or Korean tokenizers of different standards, see the
boundary precision and the boundary recall.

* Japanese: UD Japanese is tokenized in three layers, as the Balanced Corpus
  of Contemporary Written Japanese (BCCWJ) is: short units, long units and
  bunsetsu (base phrases), as the
  [UD_Japanese-GSD README](https://github.com/UniversalDependencies/UD_Japanese-GSD/blob/r2.19/README.md)
  says.
  * UD's words are short units with cardinal numbers concatenated into one
    word, so adjacent tokens made only of digits are merged on both sides
    first. Sudachi's mode A, litsea and the tokenizers that read UniDic follow
    short units (mode A scores 98.5 to 98.7 %). `kytea` and `vaporetto` (the
    same KyTea model) also split conjugated words into stem and ending.
    `rust-tinysegmenter` and the tokenizers that read IPADIC use IPADIC's
    units, Sudachi's modes B and C longer units (C the one for named entities)
    and `lindera`'s `sudachidict` the SudachiDict lexicon without Sudachi's
    split modes. The tokenizers that read the JUMAN dictionary use JUMAN's
    units, in which the past た and the て of verbs are endings of the
    conjugated verb, and な and に endings of na-adjectives; 2,033 of their
    26,168 tokens cross a long-unit boundary, most of them as し / た, し / て,
    い / た or 的 / な. `mecab` and `lindera` write the same tokens for these
    sentences with it.
  * The long units are built from the MISC field `LUWBILabel` of each word;
    they equal the words of
    [UD_Japanese-PUDLUW](https://github.com/UniversalDependencies/UD_Japanese-PUDLUW),
    the long-unit version of the same sentences. No tokenizer follows long
    units.
  * Every bunsetsu boundary (MISC `BunsetuBILabel`) is also a boundary of
    long and short units. Ignored tokens cross no boundary, and the cuts are
    those of the tokens that are scored.
  * Every tokenizer but `kytea`, `vaporetto` and `rust-tinysegmenter` has a
    boundary precision of at least 98.7 %. Every tokenizer but the two that
    read the JUMAN dictionary (90.5 %) has a boundary recall of at least
    98.8 % for long units, and every tokenizer one of at least 98.7 % for the
    8,972 bunsetsu boundaries. Sudachi's modes B and C and the tokenizers that
    read IPADIC or the JUMAN dictionary score lower on short units because
    their units are longer, not because they cut at wrong places. `kytea` and
    `vaporetto` split inside short units (い / る), and `rust-tinysegmenter`
    loses on both sides. The tokens that
    cross a bunsetsu boundary are mostly multiword entries of IPADIC (役に立つ,
    として) and named entities and idioms of `lindera`'s `sudachidict`
    (法の支配, トロイの木馬), which join words of two bunsetsu.
  * `lindera`'s `ipadic` scores higher than `mecab`'s, as lindera, since
    7.0.0, breaks unknown words at `・` and the gold data splits katakana names
    there (コリ・シューマン), while MeCab keeps such a name as one unknown
    word, as IPADIC's `char.def` puts `・` in its katakana category. 104 of
    the 106 places where `lindera` and `vibrato` segment differently are such
    names.
* Korean: the words of UD_Korean-Kaist are eojeols (the space-separated
  words) with the punctuation split off, which litsea outputs; the other
  tokenizers output morphemes. The morphemes are the parts of each word's lemma
  split at `+` (조약에 = 조약+에). They are base forms, so a word whose parts do
  not concatenate back to it (의해 = 의하+어) is left out of the morpheme scores
  on both sides, which leaves 23,517 of the 28,366 words (82.9 %) scored; a cut
  inside such a word is not counted. The tokenizers that read mecab-ko-dic have
  a boundary precision of 97.6 %, litsea cuts elsewhere than at a morpheme
  boundary in only 1 or 2 of its 48,000 cuts, and every tokenizer has a boundary
  recall of 100 % for eojeols. The sentences are not those of the PUD treebanks.
  UD_Korean-PUD is not used: it splits the copula and some endings and
  compound nouns off eojeols
  (수준이지만 = 수준 + 이지만), so only 69.4 % of its words that are not
  punctuation are eojeols, and the others are not morphemes either.
* Chinese: UD_Chinese-PUD is in traditional script and was annotated by
  Google; UD's
  [Chinese tokenization page](https://universaldependencies.org/zh/tokenization.html)
  describes no segmentation standard for it. litsea and `lindera`'s `jieba`
  are trained on UD Chinese-GSD, which Google also annotated, and on GSDSimp,
  the same sentences in simplified script. CC-CEDICT gives
  words without a segmentation standard, and smartcn is for simplified
  Chinese only. jieba's `dict.txt`, which jieba-rs embeds, is in simplified
  script, and `dict.txt.big` adds traditional forms of its words.
* English: UD's [English documentation](https://universaldependencies.org/en/index.html)
  splits clitics (do + n't, 's) and most hyphenated words (search, -, engine)
  into words, and keeps acronyms (U.S.) whole. The F1 column scores these
  words; "F1, tokens" scores the unsplit tokens (don't), which is how UAX #29
  segments.
* Thai: no word of UD_Thai-PUD contains a space, and the spaces between
  phrases are not words there; litsea outputs them as tokens of their own,
  which are dropped, as punctuation is. litsea's Thai models,
  trained on UD Thai-TUD, split more finely than the words of PUD: they output
  23,652 and 23,473 scored tokens against its 22,046 words, hence a precision
  below the recall, as litsea's documentation also reports on PUD.
* Vietnamese: UD Vietnamese writes a space between the syllables of a word, so
  a word can contain spaces (thức ăn): 375 of the 1,669 scored words of
  UD_Vietnamese-TueCL do. litsea decides at each space whether a word ends
  there. The test set is small: the two rows differ by 4 matched words (1,458
  and 1,462), and a difference of a few tenths of a point between rows is
  within the noise.
* Classical Chinese: nearly every word of UD Classical Chinese is one
  character: 631 of the 648 words of UD_Classical_Chinese-TueCL, which has no
  punctuation. Cutting at every character would score an F1 of 96.04 %
  (precision 94.74 %, recall 97.38 %). The two rows differ by 4 matched words
  (630 and 634). The test set of UD_Classical_Chinese-Kyoto is not used: it
  shares works with the train split, on which litsea's models are trained, so
  it would overstate their accuracy.

#### Japanese, UD_Japanese-PUD r2.19 (short units, long units, bunsetsu)

| Tokenizer | Dictionary / Model | F1, short units [%] | Boundary precision (short units) [%] | F1, long units [%] | Boundary recall (long units) [%] | Boundary recall (bunsetsu) [%] |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| vibrato | unidic-cwj-3.1.1 | 98.80 | 99.33 | 67.39 | 99.97 | 99.97 |
| vibrato | unidic-cwj-3.1.1+compact-dual | 98.77 | 99.32 | 67.40 | 99.97 | 99.97 |
| mecab | unidic-cwj-3.1.1 | 98.75 | 99.29 | 67.37 | 99.97 | 99.97 |
| sudachi.rs (mode A) | sudachi-dictionary-20261015-core | 98.73 | 99.44 | 67.26 | 99.93 | 99.97 |
| sudachi (mode A) | sudachi-dictionary-20261015-core | 98.47 | 99.44 | 67.34 | 99.95 | 99.97 |
| mecab | unidic-cwj-202512 | 98.46 | 98.86 | 67.02 | 99.98 | 99.97 |
| lindera | unidic-cwj | 98.46 | 98.86 | 67.02 | 99.98 | 99.97 |
| lindera | unidic | 98.36 | 98.78 | 66.79 | 99.98 | 99.98 |
| lindera | unidic-csj | 98.23 | 98.77 | 66.91 | 99.96 | 99.97 |
| litsea (japanese, two-stage) | japanese_pos.model | 97.95 | 99.17 | 67.36 | 99.81 | 99.74 |
| litsea (japanese) | japanese.model | 97.91 | 99.17 | 67.44 | 99.82 | 99.75 |
| sudachi.rs (mode B) | sudachi-dictionary-20261015-core | 95.31 | 99.79 | 70.88 | 99.92 | 99.94 |
| sudachi (mode B) | sudachi-dictionary-20261015-core | 95.04 | 99.79 | 70.97 | 99.93 | 99.94 |
| sudachi.rs (mode C) | sudachi-dictionary-20261015-core | 94.68 | 99.81 | 71.50 | 99.91 | 99.94 |
| sudachi (mode C) | sudachi-dictionary-20261015-core | 94.41 | 99.81 | 71.59 | 99.93 | 99.94 |
| lindera | ipadic | 93.41 | 99.15 | 70.18 | 99.42 | 99.45 |
| kuromoji (Lucene) | ipadic (bundled) | 93.38 | 99.12 | 70.15 | 99.42 | 99.45 |
| alyze (kuromoji) | ipadic (embedded) | 93.38 | 99.12 | 70.15 | 99.42 | 99.45 |
| mecab | ipadic 2.7.0 | 92.80 | 99.19 | 70.70 | 99.42 | 99.45 |
| vibrato | ipadic-mecab-2.7.0 | 92.80 | 99.19 | 70.70 | 99.42 | 99.45 |
| kuromoji (Atilika) | ipadic (bundled) | 92.66 | 99.15 | 70.70 | 99.42 | 99.44 |
| lindera | sudachidict | 92.09 | 99.49 | 72.84 | 99.80 | 99.78 |
| rust-tinysegmenter | - | 90.66 | 97.99 | 68.55 | 98.87 | 98.74 |
| vaporetto | kytea jp-0.4.7-5.mod | 84.87 | 91.23 | 57.27 | 99.93 | 99.89 |
| kytea | jp-0.4.7-5.mod | 84.85 | 91.21 | 57.27 | 99.95 | 99.92 |
| mecab | jumandic 7.0-20130310 | 81.94 | 99.12 | 59.00 | 90.53 | 99.54 |
| lindera | jumandic | 81.94 | 99.12 | 59.00 | 90.53 | 99.54 |

#### Korean, UD_Korean-Kaist r2.19 test (morphemes, eojeols)

| Tokenizer | Dictionary / Model | F1, morphemes [%] | Boundary precision (morphemes) [%] | F1, eojeols [%] | Boundary recall (eojeols) [%] |
| --- | --- | ---: | ---: | ---: | ---: |
| nori (Lucene) | mecab-ko-dic (bundled) | 92.80 | 97.61 | 18.25 | 100.00 |
| alyze (nori) | mecab-ko-dic (embedded) | 92.80 | 97.61 | 18.25 | 100.00 |
| mecab-ko | mecab-ko-dic 2.1.1-20180720 | 92.79 | 97.61 | 18.24 | 100.00 |
| lindera | ko-dic | 92.79 | 97.61 | 18.24 | 100.00 |
| mecab | mecab-ko-dic 2.1.1-20180720 | 92.71 | 97.58 | 18.24 | 100.00 |
| litsea (korean) | korean.model | 18.15 | 99.99 | 99.99 | 100.00 |
| litsea (korean, two-stage) | korean_pos.model | 18.15 | 99.99 | 99.99 | 100.00 |

#### Chinese, UD_Chinese-PUD r2.19 (traditional)

| Tokenizer | Dictionary / Model | Precision [%] | Recall [%] | F1 [%] |
| --- | --- | ---: | ---: | ---: |
| litsea (chinese, two-stage) | chinese_pos.model | 85.07 | 88.31 | 86.66 |
| litsea (chinese) | chinese.model | 85.05 | 88.15 | 86.57 |
| lindera | jieba | 82.53 | 88.80 | 85.55 |
| jieba-rs | dict.txt.big | 83.69 | 77.95 | 80.72 |
| lindera | cc-cedict | 79.37 | 81.69 | 80.51 |
| jieba-rs | dict.txt (embedded) | 76.29 | 73.54 | 74.89 |
| alyze (smartcn) | smartcn (embedded) | 43.29 | 61.47 | 50.80 |

#### English, UD_English-PUD r2.19

| Tokenizer | Dictionary / Model | Precision [%] | Recall [%] | F1 [%] | F1, tokens [%] |
| --- | --- | ---: | ---: | ---: | ---: |
| litsea (english, two-stage) | english_pos.model | 99.85 | 99.84 | 99.85 | 99.10 |
| litsea (english) | english.model | 99.79 | 99.75 | 99.77 | 99.03 |
| alyze (UAX #29) | - | 98.70 | 98.66 | 98.68 | 99.34 |

#### Thai, UD_Thai-PUD r2.19

| Tokenizer | Dictionary / Model | Precision [%] | Recall [%] | F1 [%] |
| --- | --- | ---: | ---: | ---: |
| litsea (thai, two-stage) | thai_pos.model | 77.48 | 82.49 | 79.91 |
| litsea (thai) | thai.model | 76.90 | 82.50 | 79.61 |

#### Vietnamese, UD_Vietnamese-TueCL r2.19 test

| Tokenizer | Dictionary / Model | Precision [%] | Recall [%] | F1 [%] |
| --- | --- | ---: | ---: | ---: |
| litsea (vietnamese, two-stage) | vietnamese_pos.model | 85.05 | 87.60 | 86.30 |
| litsea (vietnamese) | vietnamese.model | 84.97 | 87.36 | 86.14 |

#### Classical Chinese, UD_Classical_Chinese-TueCL r2.19 test

| Tokenizer | Dictionary / Model | Precision [%] | Recall [%] | F1 [%] |
| --- | --- | ---: | ---: | ---: |
| litsea (classical chinese, two-stage) | classical_chinese_pos.model | 96.21 | 97.84 | 97.02 |
| litsea (classical chinese) | classical_chinese.model | 95.89 | 97.22 | 96.55 |

## License

Licensed under either of

* Apache License, Version 2.0
  ([LICENSE-APACHE](LICENSE-APACHE) or <http://www.apache.org/licenses/LICENSE-2.0>)
* MIT license
  ([LICENSE-MIT](LICENSE-MIT) or <http://opensource.org/licenses/MIT>)

at your option.

For softwares under `thirdparty`, follow the license terms of each software.

## Contribution

Unless you explicitly state otherwise, any contribution intentionally submitted
for inclusion in the work by you, as defined in the Apache-2.0 license, shall be
dual licensed as above, without any additional terms or conditions.
