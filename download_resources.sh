#!/bin/bash

set -eux

which wget
which gunzip
which unzip
which php

# Checks "<sha256>  <file>" lines read from stdin, with sha256sum (GNU
# coreutils on Linux) or shasum (macOS).
sha256_check() {
    if command -v sha256sum > /dev/null; then
        sha256sum -c -
    else
        shasum -a 256 -c -
    fi
}

# The resources whose names do not hold their version (litsea's models and
# corpora, lindera's dictionaries, C library and PHP extension, the UD gold
# data and vibrato's dictionaries) are each recorded in "<name>.url", next to
# them, with the URL they were fetched from. The record is written only once
# the download, and its unpacking, is complete. A resource is fetched again
# when its record is missing or names another URL: when the version in the URL
# has changed, or when an earlier run stopped part way. The other resources
# hold their version in their names.

# fetched_from <target> <url>: whether <target> exists and was fetched from
# <url>.
fetched_from() {
    [ -e "$1" ] && [ -f "$1.url" ] && [ "$(cat "$1.url")" = "$2" ]
}

# record_fetch <target> <url>
record_fetch() {
    printf '%s\n' "$2" > "$1.url"
}

# fetch_file <url> <file> [<sha256>]: fetches <file> again unless it was
# fetched from <url>, and checks it against <sha256> when one is given.
fetch_file() {
    local url="$1" file="$2" sum="${3:-}"
    if fetched_from "$file" "$url"; then
        return
    fi
    rm -f "$file" "$file.url"
    wget "$url" -O "$file"
    if [ -n "$sum" ]; then
        echo "$sum  $file" | sha256_check
    fi
    record_fetch "$file" "$url"
}

# fetch_archive <url> <archive> <dir> <command...>: fetches <archive> and runs
# <command...> to unpack it into <dir>, unless <dir> was fetched from <url>.
# The old <dir> is removed first, so that no file of another version is left
# in it.
fetch_archive() {
    local url="$1" archive="$2" dir="$3"
    shift 3
    if fetched_from "$dir" "$url"; then
        return
    fi
    rm -rf "$dir" "$dir.url"
    wget "$url" -O "$archive"
    "$@"
    record_fetch "$dir" "$url"
}

pushd "./resources"

# The original URL (http://www.phontron.com/kytea/download/model/) now returns
# an HTML page, so fetch the model from the Wayback Machine's copy of it. The
# checksum rejects a truncated or different file. That download is slow, so an
# archive that an earlier run already fetched and that passes the checksum is
# reused. `wget -c` is not used: when the file is already complete, the Wayback
# Machine answers the range request with a redirect loop.
if [ ! -f "./jp-0.4.7-5.mod" ]; then
    if [ ! -f "./jp-0.4.7-5.mod.gz" ] || ! echo "963a311bb75e1685a585a2364172c9c6705a894c31f65c4c4d4d227254fb1fd4  ./jp-0.4.7-5.mod.gz" | sha256_check; then
        wget --tries=5 "https://web.archive.org/web/20250824162500id_/http://www.phontron.com/kytea/download/model/jp-0.4.7-5.mod.gz" -O "./jp-0.4.7-5.mod.gz"
        echo "963a311bb75e1685a585a2364172c9c6705a894c31f65c4c4d4d227254fb1fd4  ./jp-0.4.7-5.mod.gz" | sha256_check
    fi
    gunzip "./jp-0.4.7-5.mod.gz"
fi

if [ ! -d "./unidic-cwj-3.1.1" ]; then
    wget "https://ccd.ninjal.ac.jp/unidic_archive/cwj/3.1.1/unidic-cwj-3.1.1.zip" -O "./unidic-cwj-3.1.1.zip"
    rm -rf "./unidic-cwj-3.1.1"
    unzip "./unidic-cwj-3.1.1.zip"
fi

if [ ! -d "./unidic-cwj-202512" ]; then
    wget "https://clrd.ninjal.ac.jp/unidic_archive/2512/unidic-cwj-202512.zip" -O "./unidic-cwj-202512.zip"
    rm -rf "./unidic-cwj-202512"
    # Unlike the 3.1.1 archive, this one has no top-level directory.
    unzip "./unidic-cwj-202512.zip" -d "./unidic-cwj-202512"
fi

# mecab-ko-dic, the Korean dictionary for MeCab that lindera's ko-dic is built
# from. compile_all.sh compiles it in place.
if [ ! -d "./mecab-ko-dic-2.1.1-20180720" ]; then
    wget "https://bitbucket.org/eunjeon/mecab-ko-dic/downloads/mecab-ko-dic-2.1.1-20180720.tar.gz" -O "./mecab-ko-dic-2.1.1-20180720.tar.gz"
    echo "fd62d3d6d8fa85145528065fabad4d7cb20f6b2201e71be4081a4e9701a5b330  ./mecab-ko-dic-2.1.1-20180720.tar.gz" | sha256_check
    tar -xzf "./mecab-ko-dic-2.1.1-20180720.tar.gz"
fi

# Gold-standard data for segmentation.py (see segment_all.sh), all at UD's tag
# r2.19: the parallel UD treebanks (PUD) of Japanese, Chinese, English and
# Thai, under CC BY-SA 3.0, and the test sets of UD_Korean-Kaist,
# UD_Vietnamese-TueCL and UD_Classical_Chinese-TueCL, under CC BY-SA 4.0.
# They are fetched here rather than committed, and checked against their
# SHA-256.
mkdir -p "./gold"
fetch_gold() {
    local url="$1" sum="$2"
    fetch_file "$url" "./gold/$(basename "$url")" "$sum"
}
fetch_gold "https://raw.githubusercontent.com/UniversalDependencies/UD_Japanese-PUD/r2.19/ja_pud-ud-test.conllu" 7ac51383189bdf5513102f9f8ac7ee1b967d5449f8c2dc1a9108fa21a8f1a688
fetch_gold "https://raw.githubusercontent.com/UniversalDependencies/UD_Korean-Kaist/r2.19/ko_kaist-ud-test.conllu" b4134e421b74791df11d07da9fd19873ac2682c192214e81f47f9b2fa0b56892
fetch_gold "https://raw.githubusercontent.com/UniversalDependencies/UD_Chinese-PUD/r2.19/zh_pud-ud-test.conllu" 38ad4f76224567a275f3492a87a9b7ed91690b8f0959ee4eabac0ae022d6cf41
fetch_gold "https://raw.githubusercontent.com/UniversalDependencies/UD_English-PUD/r2.19/en_pud-ud-test.conllu" befc5e901b58732f2308b1aac5cdd804d938362ab31c9fe400c61c28e8e155d8
fetch_gold "https://raw.githubusercontent.com/UniversalDependencies/UD_Thai-PUD/r2.19/th_pud-ud-test.conllu" 0eeeaf5cf4352df2fe0b7f114e29d5ab5c1f54476faf64e99313de14d588a31b
fetch_gold "https://raw.githubusercontent.com/UniversalDependencies/UD_Vietnamese-TueCL/r2.19/vi_tuecl-ud-test.conllu" 268c662cb0584932a7792d7435bcf0d98501493d20c12ef7ebd4e8ffad4171b1
fetch_gold "https://raw.githubusercontent.com/UniversalDependencies/UD_Classical_Chinese-TueCL/r2.19/lzh_tuecl-ud-test.conllu" 596d6b22837e0e5bc72471dc6d10d80029da276c4e3298d89bfd4a1c1727fa2a

fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/resources/wagahaiwa_nekodearu.txt" "./wagahaiwa_nekodearu.txt"

fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/resources/mujeong.txt" "./mujeong.txt"

fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/resources/rulin_waishi.txt" "./rulin_waishi.txt"

fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/resources/pride_and_prejudice.txt" "./pride_and_prejudice.txt"

fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/resources/phraratchaphongsawadan.txt" "./phraratchaphongsawadan.txt"

fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/resources/viet_nam_phong_tuc.txt" "./viet_nam_phong_tuc.txt"

fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/resources/shiji.txt" "./shiji.txt"

popd

pushd "./thirdparty"
# mecab-ko is MeCab 0.996 modified for Korean. Unlike the original MeCab, it
# reads the left-space-penalty-factor that mecab-ko-dic's dicrc sets.
# 0.996-ko-0.9.2 (2015) is its last release.
if [ ! -d "./mecab-ko" ]; then
    wget "https://bitbucket.org/eunjeon/mecab-ko/downloads/mecab-0.996-ko-0.9.2.tar.gz" -O "./mecab-0.996-ko-0.9.2.tar.gz"
    echo "d0e0f696fc33c2183307d4eb87ec3b17845f90b81bf843bd0981e574ee3c38cb  ./mecab-0.996-ko-0.9.2.tar.gz" | sha256_check
    mkdir "./mecab-ko"
    tar -xzf "./mecab-0.996-ko-0.9.2.tar.gz" -C "./mecab-ko" --strip-components=1
fi
popd

pushd "./bench/sudachi-bench"
# Sudachi (Java) 0.8.2 and sudachi.rs 0.7.0 read only the V1 dictionary format,
# which is distributed under sudachidict/v1/. Both benches use this dictionary.
if [ ! -d "./sudachi-dictionary-20261015" ]; then
    wget "http://sudachi.s3-website-ap-northeast-1.amazonaws.com/sudachidict/v1/sudachi-dictionary-20261015-core.zip" -O "./sudachi-dictionary-20261015-core.zip"
    rm -rf "./sudachi-dictionary-20261015"
    unzip "./sudachi-dictionary-20261015-core.zip"
fi
popd

pushd "./bench/litsea-japanese-bench"
fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/models/japanese.model" "./japanese.model"
popd

pushd "./bench/litsea-korean-bench"
fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/models/korean.model" "./korean.model"
popd

pushd "./bench/litsea-chinese-bench"
fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/models/chinese.model" "./chinese.model"
popd

pushd "./bench/litsea-japanese-two-stage-bench"
fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/models/japanese_pos.model" "./japanese_pos.model"
popd

pushd "./bench/litsea-korean-two-stage-bench"
fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/models/korean_pos.model" "./korean_pos.model"
popd

pushd "./bench/litsea-chinese-two-stage-bench"
fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/models/chinese_pos.model" "./chinese_pos.model"
popd

pushd "./bench/litsea-english-bench"
fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/models/english.model" "./english.model"
popd

pushd "./bench/litsea-english-two-stage-bench"
fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/models/english_pos.model" "./english_pos.model"
popd

pushd "./bench/litsea-thai-bench"
fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/models/thai.model" "./thai.model"
popd

pushd "./bench/litsea-thai-two-stage-bench"
fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/models/thai_pos.model" "./thai_pos.model"
popd

pushd "./bench/litsea-vietnamese-bench"
fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/models/vietnamese.model" "./vietnamese.model"
popd

pushd "./bench/litsea-vietnamese-two-stage-bench"
fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/models/vietnamese_pos.model" "./vietnamese_pos.model"
popd

pushd "./bench/litsea-classical-chinese-bench"
fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/models/classical_chinese.model" "./classical_chinese.model"
popd

pushd "./bench/litsea-classical-chinese-two-stage-bench"
fetch_file "https://raw.githubusercontent.com/mosuka/litsea/v0.17.0/models/classical_chinese_pos.model" "./classical_chinese_pos.model"
popd

pushd "./bench/lindera-ipadic-bench"
fetch_archive "https://github.com/lindera/lindera/releases/download/v7.4.2/lindera-ipadic-7.4.2.zip" \
    "./lindera-ipadic-7.4.2.zip" "./lindera-ipadic" unzip "./lindera-ipadic-7.4.2.zip"
popd

pushd "./bench/lindera-unidic-bench"
fetch_archive "https://github.com/lindera/lindera/releases/download/v7.4.2/lindera-unidic-7.4.2.zip" \
    "./lindera-unidic-7.4.2.zip" "./lindera-unidic" unzip "./lindera-unidic-7.4.2.zip"
popd

pushd "./bench/lindera-sudachidict-bench"
fetch_archive "https://github.com/lindera/lindera/releases/download/v7.4.2/lindera-sudachidict-7.4.2.zip" \
    "./lindera-sudachidict-7.4.2.zip" "./lindera-sudachidict" unzip "./lindera-sudachidict-7.4.2.zip"
popd

pushd "./bench/lindera-unidic-cwj-bench"
fetch_archive "https://github.com/lindera/lindera/releases/download/v7.4.2/lindera-unidic-cwj-7.4.2.zip" \
    "./lindera-unidic-cwj-7.4.2.zip" "./lindera-unidic-cwj" unzip "./lindera-unidic-cwj-7.4.2.zip"
popd

pushd "./bench/lindera-unidic-csj-bench"
fetch_archive "https://github.com/lindera/lindera/releases/download/v7.4.2/lindera-unidic-csj-7.4.2.zip" \
    "./lindera-unidic-csj-7.4.2.zip" "./lindera-unidic-csj" unzip "./lindera-unidic-csj-7.4.2.zip"
popd

pushd "./bench/lindera-cc-cedict-bench"
fetch_archive "https://github.com/lindera/lindera/releases/download/v7.4.2/lindera-cc-cedict-7.4.2.zip" \
    "./lindera-cc-cedict-7.4.2.zip" "./lindera-cc-cedict" unzip "./lindera-cc-cedict-7.4.2.zip"
popd

pushd "./bench/lindera-jieba-bench"
fetch_archive "https://github.com/lindera/lindera/releases/download/v7.4.2/lindera-jieba-7.4.2.zip" \
    "./lindera-jieba-7.4.2.zip" "./lindera-jieba" unzip "./lindera-jieba-7.4.2.zip"
popd

pushd "./bench/lindera-ko-dic-bench"
fetch_archive "https://github.com/lindera/lindera/releases/download/v7.4.2/lindera-ko-dic-7.4.2.zip" \
    "./lindera-ko-dic-7.4.2.zip" "./lindera-ko-dic" unzip "./lindera-ko-dic-7.4.2.zip"
popd

pushd "./bench/lindera-jumandic-bench"
fetch_archive "https://github.com/lindera/lindera/releases/download/v7.4.2/lindera-jumandic-7.4.2.zip" \
    "./lindera-jumandic-7.4.2.zip" "./lindera-jumandic" unzip "./lindera-jumandic-7.4.2.zip"
popd

# lindera's C API, for the C and Go benches: the release archive of this
# platform, with lindera.h, the shared and the static library and their
# pkg-config files, extracted to ./thirdparty/lindera-c.
pushd "./thirdparty"
case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) lindera_c_target=x86_64-unknown-linux-gnu ;;
    Linux-aarch64) lindera_c_target=aarch64-unknown-linux-gnu ;;
    Darwin-arm64) lindera_c_target=aarch64-apple-darwin ;;
    Darwin-x86_64) lindera_c_target=x86_64-apple-darwin ;;
    *) echo "lindera publishes no C library for $(uname -s) $(uname -m)" >&2; exit 1 ;;
esac
lindera_c_url="https://github.com/lindera/lindera/releases/download/v7.4.2/lindera-c-${lindera_c_target}-7.4.2.zip"
if ! fetched_from "./lindera-c" "$lindera_c_url"; then
    rm -rf "./lindera-c" "./lindera-c.url" "./lindera-c-${lindera_c_target}-7.4.2"
    wget "$lindera_c_url" -O "./lindera-c-${lindera_c_target}-7.4.2.zip"
    unzip "./lindera-c-${lindera_c_target}-7.4.2.zip"
    mv "./lindera-c-${lindera_c_target}-7.4.2" "./lindera-c"
    record_fetch "./lindera-c" "$lindera_c_url"
fi
popd

# lindera's PHP extension, as lindera builds it for PIE: the zip that matches
# the version and the thread safety of the local php, extracted to ./ext. The
# zip's name holds the version of php, so a new php fetches it again.
pushd "./bench/lindera-php-bench"
php_version=$(php -r 'echo PHP_MAJOR_VERSION, ".", PHP_MINOR_VERSION;')
php_thread=$(php -r 'echo PHP_ZTS ? "zts" : "nts";')
case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) php_platform=x86_64-linux-glibc ;;
    Linux-aarch64) php_platform=arm64-linux-glibc ;;
    Darwin-arm64) php_platform=arm64-darwin-bsdlibc ;;
    *) echo "lindera publishes no PHP extension for $(uname -s) $(uname -m)" >&2; exit 1 ;;
esac
php_zip="php_lindera-v7.4.2_php${php_version}-${php_platform}-${php_thread}.zip"
fetch_archive "https://github.com/lindera/lindera/releases/download/v7.4.2/${php_zip}" \
    "./${php_zip}" "./ext" unzip "./${php_zip}" -d "./ext"
popd

# vibrato's dictionaries. Their names hold the version of the dictionary, not
# that of vibrato, whose release must match the vibrato crate of the bench.
pushd "./bench/vibrato-bench"
fetch_archive "https://github.com/daac-tools/vibrato/releases/download/v0.5.0/ipadic-mecab-2_7_0.tar.xz" \
    "./ipadic-mecab-2_7_0.tar.xz" "./ipadic-mecab-2_7_0" tar -xf "./ipadic-mecab-2_7_0.tar.xz"
fetch_archive "https://github.com/daac-tools/vibrato/releases/download/v0.5.0/unidic-cwj-3_1_1.tar.xz" \
    "./unidic-cwj-3_1_1.tar.xz" "./unidic-cwj-3_1_1" tar -xf "./unidic-cwj-3_1_1.tar.xz"
fetch_archive "https://github.com/daac-tools/vibrato/releases/download/v0.5.0/unidic-cwj-3_1_1+compact-dual.tar.xz" \
    "./unidic-cwj-3_1_1+compact-dual.tar.xz" "./unidic-cwj-3_1_1+compact-dual" tar -xf "./unidic-cwj-3_1_1+compact-dual.tar.xz"
popd

# jieba's dictionary for traditional Chinese (extra_dict/dict.txt.big of jieba
# v0.42.1), which the jieba-rs bench reads with the argument `big`. jieba-rs
# embeds jieba's default dictionary, dict.txt.
pushd "./bench/jieba-rs-bench"
if [ ! -f "./dict.txt.big" ]; then
    wget "https://raw.githubusercontent.com/fxsjy/jieba/v0.42.1/extra_dict/dict.txt.big" -O "./dict.txt.big"
fi
echo "b16011275c42955ccd81fc1adecc93a59dbb7926af69d93fc95d4943d40f6aad  ./dict.txt.big" | sha256_check
popd
