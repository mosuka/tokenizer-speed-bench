#!/bin/bash

set -eux

which java

# Runs a command via `/usr/bin/time`, passing through the command's own
# stdout/stderr as before, then emits a MaxRSS-<name> line derived from
# time's maximum resident set size report so stats.py can aggregate it
# the same way it already does for the Elapsed-<name> lines.
#
# GNU time on Linux (`-v`) reports "Maximum resident set size" in KB. macOS's
# BSD time has no `-v`; its `-l` reports "maximum resident set size" in bytes,
# which is converted to KB here.
measure_rss() {
    local name="$1"
    shift
    local logfile
    logfile=$(mktemp)
    if [ "$(uname)" = "Darwin" ]; then
        /usr/bin/time -l "$@" 2>"$logfile"
        cat "$logfile" >&2
        awk -v name="$name" '/maximum resident set size/ { print "MaxRSS-" name ": " int($1 / 1024) " [KB]" }' "$logfile"
    else
        /usr/bin/time -v "$@" 2>"$logfile"
        cat "$logfile" >&2
        awk -v name="$name" '/Maximum resident set size/ { print "MaxRSS-" name ": " $NF " [KB]" }' "$logfile"
    fi
    rm -f "$logfile"
}

# Number of measured iterations after the warm-up. Lower it for a quick,
# rough run, e.g. `ITERATIONS=10 ./run_all.sh`.
ITERATIONS="${ITERATIONS:-100}"

# The input of each language. segment_all.sh points them at gold sentences;
# they must be absolute paths, since the Java benches run in their own
# directories.
INPUT_DATA="${INPUT_DATA:-$PWD/resources/wagahaiwa_nekodearu.txt}"
INPUT_DATA_KO="${INPUT_DATA_KO:-$PWD/resources/mujeong.txt}"
INPUT_DATA_ZH="${INPUT_DATA_ZH:-$PWD/resources/rulin_waishi.txt}"
INPUT_DATA_EN="${INPUT_DATA_EN:-$PWD/resources/pride_and_prejudice.txt}"

# With SEGMENT_DIR=<dir>, the series are not timed: each runs once with
# BENCH_TOKENS=<dir>/<series>.txt, which makes the bench write its
# segmentation for segmentation.py (see segment_all.sh).
if [ -n "${SEGMENT_DIR:-}" ]; then
    mkdir -p "$SEGMENT_DIR"
    SEGMENT_DIR=$(cd "$SEGMENT_DIR" && pwd)
    measure_rss() {
        local name="$1"
        shift
        BENCH_TOKENS="$SEGMENT_DIR/$name.txt" "$@" > /dev/null
    }
    ITERATIONS=0
fi

# iter=0 is a warm-up to avoid unfair results due to lazy loading.
for i in $(seq 0 "$ITERATIONS")
do
    echo "iter" $i

    measure_rss "vaporetto" ./bench/vaporetto-bench/target/release/vaporetto-bench < $INPUT_DATA

    LD_LIBRARY_PATH=$PWD/thirdparty/kytea/tmpusr/lib measure_rss "kytea" ./bench/kytea-bench/a.out -model "./resources/jp-0.4.7-5.mod" < $INPUT_DATA

    LD_LIBRARY_PATH=$PWD/thirdparty/mecab/tmpusr/lib measure_rss "mecab-ipadic-2_7_0" ./bench/mecab-ipadic-2_7_0-bench/a.out < $INPUT_DATA

    LD_LIBRARY_PATH=$PWD/thirdparty/mecab/tmpusr/lib measure_rss "mecab-unidic-3_1_1" ./bench/mecab-unidic-3_1_1-bench/a.out < $INPUT_DATA

    LD_LIBRARY_PATH=$PWD/thirdparty/mecab/tmpusr/lib measure_rss "mecab-unidic-202512" ./bench/mecab-unidic-202512-bench/a.out < $INPUT_DATA

    LD_LIBRARY_PATH=$PWD/thirdparty/mecab/tmpusr/lib measure_rss "mecab-jumandic-7_0" ./bench/mecab-jumandic-7_0-bench/a.out < $INPUT_DATA

    LD_LIBRARY_PATH=$PWD/thirdparty/mecab/tmpusr/lib measure_rss "mecab-ko-dic-2_1_1" ./bench/mecab-ko-dic-2_1_1-bench/a.out < $INPUT_DATA_KO

    LD_LIBRARY_PATH=$PWD/thirdparty/mecab-ko/tmpusr/lib measure_rss "mecab-ko-ko-dic-2_1_1" ./bench/mecab-ko-ko-dic-2_1_1-bench/a.out < $INPUT_DATA_KO

    pushd ./bench/kuromoji-bench
    measure_rss "kuromoji" java -cp "target/classes:$(cat classpath.txt)" kuromoji_bench.App < $INPUT_DATA
    popd

    pushd ./bench/lucene-kuromoji-bench
    measure_rss "lucene-kuromoji" java -cp "target/classes:$(cat classpath.txt)" lucene_kuromoji_bench.App < $INPUT_DATA
    popd

    pushd ./bench/lucene-nori-bench
    measure_rss "lucene-nori" java -cp "target/classes:$(cat classpath.txt)" lucene_nori_bench.App < $INPUT_DATA_KO
    popd

    measure_rss "lindera-ipadic" ./bench/lindera-ipadic-bench/target/release/lindera-ipadic-bench < $INPUT_DATA

    measure_rss "lindera-unidic" ./bench/lindera-unidic-bench/target/release/lindera-unidic-bench < $INPUT_DATA

    measure_rss "lindera-sudachidict" ./bench/lindera-sudachidict-bench/target/release/lindera-sudachidict-bench < $INPUT_DATA

    measure_rss "lindera-unidic-cwj" ./bench/lindera-unidic-cwj-bench/target/release/lindera-unidic-cwj-bench < $INPUT_DATA

    measure_rss "lindera-unidic-csj" ./bench/lindera-unidic-csj-bench/target/release/lindera-unidic-csj-bench < $INPUT_DATA

    measure_rss "lindera-jumandic" ./bench/lindera-jumandic-bench/target/release/lindera-jumandic-bench < $INPUT_DATA

    measure_rss "lindera-cc-cedict" ./bench/lindera-cc-cedict-bench/target/release/lindera-cc-cedict-bench < $INPUT_DATA_ZH

    measure_rss "lindera-jieba" ./bench/lindera-jieba-bench/target/release/lindera-jieba-bench < $INPUT_DATA_ZH

    measure_rss "lindera-ko-dic" ./bench/lindera-ko-dic-bench/target/release/lindera-ko-dic-bench < $INPUT_DATA_KO

    # Sudachi's split modes A, B and C, with the same bench and dictionary.
    pushd ./bench/sudachi-bench
    measure_rss "sudachi-a" java -cp "target/classes:$(cat classpath.txt)" sudachi_bench.App A < $INPUT_DATA
    measure_rss "sudachi-b" java -cp "target/classes:$(cat classpath.txt)" sudachi_bench.App B < $INPUT_DATA
    measure_rss "sudachi-c" java -cp "target/classes:$(cat classpath.txt)" sudachi_bench.App C < $INPUT_DATA
    popd

    measure_rss "sudachi.rs-a" ./bench/sudachirs-bench/target/release/sudachirs-bench A < $INPUT_DATA
    measure_rss "sudachi.rs-b" ./bench/sudachirs-bench/target/release/sudachirs-bench B < $INPUT_DATA
    measure_rss "sudachi.rs-c" ./bench/sudachirs-bench/target/release/sudachirs-bench C < $INPUT_DATA

    measure_rss "rust-tinysegmenter" ./bench/rust-tinysegmenter-bench/target/release/rust-tinysegmenter-bench < $INPUT_DATA

    measure_rss "litsea-japanese" ./bench/litsea-japanese-bench/target/release/litsea-japanese-bench < $INPUT_DATA

    measure_rss "litsea-korean" ./bench/litsea-korean-bench/target/release/litsea-korean-bench < $INPUT_DATA_KO

    measure_rss "litsea-chinese" ./bench/litsea-chinese-bench/target/release/litsea-chinese-bench < $INPUT_DATA_ZH

    measure_rss "litsea-japanese-two-stage" ./bench/litsea-japanese-two-stage-bench/target/release/litsea-japanese-two-stage-bench < $INPUT_DATA

    measure_rss "litsea-korean-two-stage" ./bench/litsea-korean-two-stage-bench/target/release/litsea-korean-two-stage-bench < $INPUT_DATA_KO

    measure_rss "litsea-chinese-two-stage" ./bench/litsea-chinese-two-stage-bench/target/release/litsea-chinese-two-stage-bench < $INPUT_DATA_ZH

    measure_rss "litsea-english" ./bench/litsea-english-bench/target/release/litsea-english-bench < $INPUT_DATA_EN

    measure_rss "litsea-english-two-stage" ./bench/litsea-english-two-stage-bench/target/release/litsea-english-two-stage-bench < $INPUT_DATA_EN

    measure_rss "vibrato-ipadic-mecab-2_7_0" ./bench/vibrato-bench/target/release/vibrato-bench --dictname="ipadic-mecab-2_7_0" < $INPUT_DATA

    measure_rss "vibrato-unidic-cwj-3_1_1" ./bench/vibrato-bench/target/release/vibrato-bench --dictname="unidic-cwj-3_1_1" < $INPUT_DATA

    measure_rss "vibrato-unidic-cwj-3_1_1+compact-dual" ./bench/vibrato-bench/target/release/vibrato-bench --dictname="unidic-cwj-3_1_1+compact-dual" < $INPUT_DATA

    measure_rss "alyze-kuromoji" ./bench/alyze-kuromoji-bench/target/release/alyze-kuromoji-bench < $INPUT_DATA

    measure_rss "alyze-nori" ./bench/alyze-nori-bench/target/release/alyze-nori-bench < $INPUT_DATA_KO

    measure_rss "alyze-smartcn" ./bench/alyze-smartcn-bench/target/release/alyze-smartcn-bench < $INPUT_DATA_ZH

    measure_rss "alyze-uax29" ./bench/alyze-uax29-bench/target/release/alyze-uax29-bench < $INPUT_DATA_EN
done
