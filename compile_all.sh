#!/bin/bash

set -eux

which patch
which cargo
which autoreconf
which libtool
which make
which mvn
which gcc
which pkg-config
which go
which dotnet
which python3
which gem

# Build thirdparty libraries

pushd "./thirdparty/mecab/mecab"
./configure --prefix=$(cd .. && pwd)/tmpusr --libdir=$(cd .. && pwd)/tmpusr/lib
make
make install
popd

pushd "./thirdparty/mecab/mecab-ipadic"
./configure --with-charset=utf8 --prefix=$(cd .. && pwd)/tmpusr --with-mecab-config=../mecab/mecab-config
make
make install
popd

# mecab-jumandic 7.0-20130310, which lindera's jumandic is built from. Its
# sources are in UTF-8, but six lines of AuxV.csv end in the middle of a
# character, and MeCab would output those words as tokens that split a
# character. lindera skips the lines that are not valid UTF-8, and so does this
# build, so that MeCab and lindera read the same words: the sources are copied
# to ./thirdparty/mecab-jumandic, leaving the submodule unchanged, and those
# lines are removed from the copy. The dictionary is installed into the dicdir
# of mecab-config, next to ipadic.
rm -rf "./thirdparty/mecab-jumandic"
cp -Rp "./thirdparty/mecab/mecab-jumandic" "./thirdparty/mecab-jumandic"
pushd "./thirdparty/mecab-jumandic"
for csv in ./*.csv; do
    perl -ne 'print if utf8::decode(my $line = $_)' "$csv" > "$csv.valid"
    echo "$csv: $(($(wc -l < "$csv") - $(wc -l < "$csv.valid"))) lines that are not valid UTF-8 removed"
    mv "$csv.valid" "$csv"
done
./configure --with-charset=utf-8 --prefix=$(cd ../mecab && pwd)/tmpusr --with-mecab-config=../mecab/mecab/mecab-config
make clean
make
make install
popd

pushd "./thirdparty/kytea"
# Homebrew installs GNU libtool's libtoolize as glibtoolize on macOS, and
# /usr/bin/libtool there is Apple's unrelated tool.
if [ "$(uname)" = "Darwin" ]; then
    which glibtoolize
    LIBTOOLIZE=glibtoolize autoreconf -i
else
    autoreconf -i
fi
./configure --prefix=$(pwd)/tmpusr --libdir=$(pwd)/tmpusr/lib
make
make install
popd

pushd "./thirdparty/mecab-ko"
./configure --prefix=$(pwd)/tmpusr --libdir=$(pwd)/tmpusr/lib
make
make install
popd

# Compile mecab-ko-dic in place with mecab-ko's mecab-dict-index. The release
# has no aclocal.m4, so after `./configure` its Makefile tries to regenerate
# the build system with automake 1.11 and fails; this runs the command of its
# Makefile directly instead. The mecab-dict-index of mecab-ko and of the
# original MeCab write the same files, and both mecab-ko-dic benches read them.
pushd "./resources/mecab-ko-dic-2.1.1-20180720"
../../thirdparty/mecab-ko/tmpusr/libexec/mecab/mecab-dict-index -d . -o . -f UTF-8 -t UTF-8
popd

# Build benches

pushd "./bench/vaporetto-bench"
cargo build --release
popd

pushd "./bench/kytea-bench"
LIBRARY_PATH=$(cd ../.. && pwd)/thirdparty/kytea/tmpusr/lib g++ -std=c++11 -O3 ./main.cc -I../../thirdparty/kytea/tmpusr/include -lkytea
popd

pushd "./bench/mecab-ipadic-2_7_0-bench"
LIBRARY_PATH=$(cd ../.. && pwd)/thirdparty/mecab/tmpusr/lib g++ -std=c++11 -O3 ./main.cc -I../../thirdparty/mecab/tmpusr/include -lmecab
popd

pushd "./bench/mecab-unidic-3_1_1-bench"
LIBRARY_PATH=$(cd ../.. && pwd)/thirdparty/mecab/tmpusr/lib g++ -std=c++11 -O3 ./main.cc -I../../thirdparty/mecab/tmpusr/include -lmecab
popd

pushd "./bench/mecab-unidic-202512-bench"
LIBRARY_PATH=$(cd ../.. && pwd)/thirdparty/mecab/tmpusr/lib g++ -std=c++11 -O3 ./main.cc -I../../thirdparty/mecab/tmpusr/include -lmecab
popd

pushd "./bench/mecab-jumandic-7_0-bench"
LIBRARY_PATH=$(cd ../.. && pwd)/thirdparty/mecab/tmpusr/lib g++ -std=c++11 -O3 ./main.cc -I../../thirdparty/mecab/tmpusr/include -lmecab
popd

pushd "./bench/mecab-ko-dic-2_1_1-bench"
LIBRARY_PATH=$(cd ../.. && pwd)/thirdparty/mecab/tmpusr/lib g++ -std=c++11 -O3 ./main.cc -I../../thirdparty/mecab/tmpusr/include -lmecab
popd

pushd "./bench/mecab-ko-ko-dic-2_1_1-bench"
LIBRARY_PATH=$(cd ../.. && pwd)/thirdparty/mecab-ko/tmpusr/lib g++ -std=c++11 -O3 ./main.cc -I../../thirdparty/mecab-ko/tmpusr/include -lmecab
popd

pushd "./bench/kuromoji-bench"
mvn compile
# Resolve the runtime classpath once here so run_all.sh can launch the JVM
# directly with `java -cp`, instead of going through `mvn exec:java`, which
# would run in the same JVM as Maven itself and inflate the measured RSS.
mvn dependency:build-classpath -Dmdep.outputFile=classpath.txt
popd

pushd "./bench/lindera-ipadic-bench"
cargo build --release
popd

pushd "./bench/lindera-unidic-bench"
cargo build --release
popd

pushd "./bench/lindera-sudachidict-bench"
cargo build --release
popd

pushd "./bench/lindera-unidic-cwj-bench"
cargo build --release
popd

pushd "./bench/lindera-unidic-csj-bench"
cargo build --release
popd

pushd "./bench/lindera-jumandic-bench"
cargo build --release
popd

pushd "./bench/lindera-cc-cedict-bench"
cargo build --release
popd

pushd "./bench/lindera-jieba-bench"
cargo build --release
popd

pushd "./bench/lindera-ko-dic-bench"
cargo build --release
popd

pushd "./bench/sudachi-bench"
mvn compile
mvn dependency:build-classpath -Dmdep.outputFile=classpath.txt
popd

pushd "./bench/lucene-kuromoji-bench"
mvn compile
mvn dependency:build-classpath -Dmdep.outputFile=classpath.txt
popd

pushd "./bench/lucene-nori-bench"
mvn compile
mvn dependency:build-classpath -Dmdep.outputFile=classpath.txt
popd

pushd "./bench/sudachirs-bench"
cargo build --release
popd

pushd "./bench/rust-tinysegmenter-bench"
cargo build --release
popd

pushd "./bench/litsea-japanese-bench"
cargo build --release
popd

pushd "./bench/litsea-korean-bench"
cargo build --release
popd

pushd "./bench/litsea-chinese-bench"
cargo build --release
popd

pushd "./bench/litsea-japanese-two-stage-bench"
cargo build --release
popd

pushd "./bench/litsea-korean-two-stage-bench"
cargo build --release
popd

pushd "./bench/litsea-chinese-two-stage-bench"
cargo build --release
popd

pushd "./bench/litsea-english-bench"
cargo build --release
popd

pushd "./bench/litsea-english-two-stage-bench"
cargo build --release
popd

pushd "./bench/litsea-thai-bench"
cargo build --release
popd

pushd "./bench/litsea-thai-two-stage-bench"
cargo build --release
popd

pushd "./bench/litsea-vietnamese-bench"
cargo build --release
popd

pushd "./bench/litsea-vietnamese-two-stage-bench"
cargo build --release
popd

pushd "./bench/litsea-classical-chinese-bench"
cargo build --release
popd

pushd "./bench/litsea-classical-chinese-two-stage-bench"
cargo build --release
popd

pushd "./bench/vibrato-bench"
cargo build --release
popd

# alyze's build script downloads the dictionaries of the enabled features from
# its GitHub release, checks their SHA-256 and embeds them in the executable.
pushd "./bench/alyze-kuromoji-bench"
cargo build --release
popd

pushd "./bench/alyze-nori-bench"
cargo build --release
popd

pushd "./bench/alyze-smartcn-bench"
cargo build --release
popd

pushd "./bench/alyze-uax29-bench"
cargo build --release
popd

pushd "./bench/jieba-rs-bench"
cargo build --release
popd

# lindera's bindings. run_all.sh gives them the dictionary of the
# lindera-ipadic bench.

# C: the shared library of ./thirdparty/lindera-c, found with pkg-config. The
# rpath lets the executable find it at run time (on macOS, the library names
# itself @rpath/liblindera.dylib).
pushd "./bench/lindera-c-bench"
lindera_c_lib=$(cd ../.. && pwd)/thirdparty/lindera-c/lib
gcc -std=c11 -O3 ./main.c $(PKG_CONFIG_PATH=$lindera_c_lib/pkgconfig pkg-config --cflags --libs lindera) -Wl,-rpath,$lindera_c_lib
popd

# Go: lindera-go links the static library of the same archive, which
# pkg-config finds as lindera-static. Go's build cache does not detect changes
# to C libraries (see `go help cache`): it does not hash pkg-config's output,
# so a lindera-go package built from another checkout keeps that checkout's
# path to liblindera.a, and the link fails once the path is gone. -a rebuilds
# the packages instead.
pushd "./bench/lindera-go-bench"
PKG_CONFIG_PATH=$(cd ../.. && pwd)/thirdparty/lindera-c/lib/pkgconfig go build -a -o lindera-go-bench .
popd

# Java: the jar of dev.lindera:lindera holds the native library.
pushd "./bench/lindera-java-bench"
mvn compile
mvn dependency:build-classpath -Dmdep.outputFile=classpath.txt
popd

# .NET: the package Lindera holds the native library. No build server is
# started, so that none stays behind while run_all.sh measures.
pushd "./bench/lindera-dotnet-bench"
dotnet build -c Release --disable-build-servers
popd

# Python: the wheel of lindera, in a virtual environment of its own.
pushd "./bench/lindera-python-bench"
python3 -m venv .venv
./.venv/bin/pip install -r requirements.txt
popd

# Ruby: lindera is a source gem, which builds its extension with Rust (and
# needs Ruby's headers and libclang); it is installed in ./gems.
pushd "./bench/lindera-ruby-bench"
gem install --install-dir ./gems --no-document lindera -v 7.4.2
popd
