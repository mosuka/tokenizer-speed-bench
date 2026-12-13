# 各種トークナイザのベンチマーク

[English](README.md) | 日本語

このリポジトリには、各種トークナイザのベンチマークツールが含まれています。

## 概要

ベンチマークを実行するには、以下の 2 つのステップを実行します。

### 準備

以下のコマンドで、リソース（モデルデータなど）の準備とソースコードの
コンパイルを行います。

```sh
% git submodule update --init
% ./download_resources.sh
% ./compile_all.sh
```

トークナイザやリソースの版が変わった後（`git pull` の後など）は、
`./download_resources.sh` と `./compile_all.sh` を流し直します。
`./download_resources.sh` は、名前に版を含まないリソース（litsea の
モデルとコーパス、lindera の辞書・C ライブラリ・PHP 拡張、Universal
Dependencies のデータ、vibrato の辞書）の取得元の URL を、隣の
`<名前>.url` に記録し、その URL が変わったときと、前の取得が終わらなかった
ときに取り直します。

スクリプトは Linux と macOS で動きます（mecab-ko のビルドと、lindera の
バインディングのベンチは Linux でだけ確かめています）。下の結果は Linux で
計測しています。
Rust と以下のパッケージを入れてから、上のコマンドを実行します。
Ubuntu では、`./compile_all.sh` が確かめる `libtool` コマンドは
`libtool-bin` に、`./run_all.sh` がピークメモリの計測に使う
`/usr/bin/time` は `time` に入っています。Lucene のベンチには Java 21 以上が
要ります。lindera のバインディングのベンチには、Go 1.26 以上、.NET 10 SDK、
`venv` の使える Python 3.10 以上、PHP 8.1〜8.5（lindera が拡張をビルドして
いる版）、ヘッダーと libclang の揃った Ruby 3.1 以上が要ります。Ruby の
`lindera` の gem は、拡張をソースから Rust でビルドするためです。

```sh
% sudo apt install build-essential patch autoconf automake \
    libtool libtool-bin default-jdk-headless maven \
    wget unzip xz-utils time pkg-config golang-go dotnet-sdk-10.0 \
    python3-venv php-cli ruby-dev libclang-dev
```

macOS では、Rust、JDK（21 以上）、Xcode Command Line Tools と、
以下のツールを Homebrew で入れます。
Windows では WSL で実行してください。

```sh
% brew install wget autoconf automake libtool maven
```

### 計測

各トークナイザの速度を計測するには、以下のコマンドを実行します。
`./run_all.sh` を途中で停止した場合でも、`./stats.py` はその時点までの
結果から統計を算出します。

```sh
% ./run_all.sh | tee ./results
% ./stats.py < ./results
```

`./run_all.sh` は、各トークナイザを 1 回のウォームアップの後に 100 回計測します。
ざっくり比べるときは、`ITERATIONS` で計測の回数を減らせます。

```sh
% ITERATIONS=10 ./run_all.sh | tee ./results
```

各トークナイザの分かち書きを評価するには（[分割の精度](#分割の精度)）、
以下のコマンドを実行します。各トークナイザを、上のコーパスと、
`./download_resources.sh` が取得する正解のデータで 1 回ずつ実行し、表を
出力します。

```sh
% ./segment_all.sh | tee ./accuracy
```

## トークナイザ

表では、次のトークナイザを比べます。分割の方式は、次の 3 種類のどれかです。

* **辞書**: 文の中から辞書の語を引き、候補をラティスに並べ、合計のコストが最も
  小さい経路を Viterbi 法で選びます。単位は辞書の語なので、同じトークナイザでも
  辞書が違えば分割が変わります。
* **分類器**: 文字と文字の間ごとに、そこが語の境界かどうかを、周りの文字から
  判定します。判定のモデルは、分割済みのコーパスから学習したものです。辞書は
  要らず、単位は学習に使ったコーパスの単位になります。
* **ルール**: ルールが定める語の境界で分割します。

| トークナイザ | 実装の言語 | 種類 | 方式 | 計測した言語 |
| --- | --- | --- | --- | --- |
| [mecab](https://github.com/taku910/mecab) | C++ | 辞書 | コストを条件付き確率場（CRF）で学習 | 日本語、韓国語 |
| [mecab-ko](https://bitbucket.org/eunjeon/mecab-ko) | C++ | 辞書 | 韓国語向けの MeCab の fork で、空白の後の一部の品詞のコストを上げる | 韓国語 |
| [lindera](https://github.com/lindera/lindera) | Rust | 辞書 | kuromoji-rs から fork したもので、出どころの違う多くの辞書を読む。C・Go・Java・.NET・Python・PHP・Ruby のバインディングからも計測する | 日本語、韓国語、中国語 |
| [vibrato](https://github.com/daac-tools/vibrato) | Rust | 辞書 | Viterbi 法の高速な実装 | 日本語 |
| [sudachi](https://github.com/WorksApplications/Sudachi) | Java | 辞書 | 3 つの分割モード（A、B、C）を持ち、表には 3 つとも載せる | 日本語 |
| [sudachi.rs](https://github.com/WorksApplications/sudachi.rs) | Rust | 辞書 | Sudachi の Rust の実装で、表には 3 つのモードとも載せる | 日本語 |
| [kuromoji (Atilika)](https://github.com/atilika/kuromoji) | Java | 辞書 | jar に IPADIC を同梱 | 日本語 |
| [kuromoji (Lucene)](https://lucene.apache.org/) | Java | 辞書 | Lucene の日本語の解析モジュールで、IPADIC を同梱 | 日本語 |
| [nori (Lucene)](https://lucene.apache.org/) | Java | 辞書 | Lucene の韓国語の解析モジュールで、mecab-ko-dic を同梱 | 韓国語 |
| [alyze](https://github.com/turbopuffer/alyze) | Rust | 辞書、ルール | Lucene の kuromoji・nori の移植と、smartcn（簡体字向けの、ICTCLAS の辞書の上の隠れマルコフモデル）の移植、UAX #29 のトークナイザ（ルール） | 日本語、韓国語、中国語、英語 |
| [jieba-rs](https://github.com/messense/jieba-rs) | Rust | 辞書 | jieba の Rust の実装。語のコストは辞書の頻度から求め（連接コストは無い）、辞書にない文字の並びは隠れマルコフモデル（HMM）で分割する | 中国語 |
| [kytea](https://github.com/neubig/kytea) | C++ | 分類器 | SVM かロジスティック回帰による点予測 | 日本語 |
| [vaporetto](https://github.com/daac-tools/vaporetto) | Rust | 分類器 | 点予測で、KyTea のモデルを読む | 日本語 |
| [rust-tinysegmenter](https://github.com/woxtu/rust-tinysegmenter) | Rust | 分類器 | TinySegmenter の Rust の実装。モデルはブースティングで学習したもので、MeCab と IPADIC と同じ単位で分割する | 日本語 |
| [litsea](https://github.com/mosuka/litsea) | Rust | 分類器 | TinySegmenter に着想を得た AdaBoost。two-stage のモデルは、境界と品詞を平均化パーセプトロンで学習する | 日本語、韓国語、中国語、英語、タイ語、ベトナム語、漢文 |

一部のトークナイザを計測した条件（版、設定、辞書）は、[分割の速度](#分割の速度)の
注記に書いています。

## 分割の速度

2026-12-12 に以下の環境で計測しました。

* マシン: GMKtec EVO-X2、AMD Ryzen AI MAX+ 395（16 コア、32 スレッド）
* メモリ: 128 GiB（うち 2 GiB を内蔵 GPU の VRAM に割り当て）
* OS: Ubuntu 26.04.1 LTS（Linux 7.0.0-43-generic）、CPU の周波数の
  governor は `performance`
* ツールチェーン: rustc 1.100.1, OpenJDK 25.0.5.1, Apache Maven 3.9.12,
  gcc と g++ 15.2.0, Go 1.26.8, .NET SDK 10.0.116, Python 3.14.4,
  PHP 8.5.4（NTS）, Ruby 3.3.8

2026-11-11 までの計測結果は MacBook Air（Apple M4、macOS 27.2）で
lindera 6.2.0 を、2026-09-29 までの計測結果は別のマシン（Intel Core
i7-1185G7、Ubuntu 24.04）で古いバージョンを計測したものなので、
どちらも今回の結果とは比較できません。

各トークナイザはコーパスを 100 回分かち書きします（ウォームアップ 1 回を
実施し、統計からは除外）。速度（Speed）は 1 秒あたりの処理文字数で、
大きいほど高速です。表は速度の速い順に並べます。標準偏差（Std dev）は
100 回の反復にわたる母標準偏差です。

`litsea (*, two-stage)` は `Segmenter::with_two_stage_learner` により
1 つのモデルファイルで分かち書きと品詞付与を同時に行うモードで、ほかの
litsea は分かち書きだけを行います。ここで計測した litsea 0.17.0 では、
日本語・中国語・英語のモデルが新しいファイルなので、0.16.0 で計測した行とは
比較できません（中国語のモデルは、GSD に加えて、同じ文を簡体字で書いた
UD Chinese-GSDSimp でも学習しています）。韓国語のモデルは 0.16.0 と同じ
ファイルです。0.17.0 は、two-stage の行が呼ぶ `segment_with_pos` も速くしました。
同じモデルの韓国語の two-stage の行は、0.16.0 より 37 % 速くなっています。
0.17.0 では、タイ語・ベトナム語・漢文のモデルも加わりました。
これらは litsea 自身のベンチマークのコーパスで計測します。litsea の文書に
よれば、どれも Wikisource のパブリックドメインの文書です。
`phraratchaphongsawadan.txt` はシャムの王室年代記（Royal Autograph
Chronicle）で、タイ語のモデルの学習のデータと同じく、句の間に空白があります。
`viet_nam_phong_tuc.txt` は Phan Kế Bính の Việt Nam phong tục（1915 年）で、
音節の間に空白があり、翻刻した版の綴りのまま、一部の複合語の音節をハイフンで
つないでいます（`Phật-giáo` など）。`shiji.txt` は司馬遷の史記の 85 章で、
漢文のモデルが学習した UD Classical_Chinese-Kyoto の文と同じく、句読点も
空白もありません。

`lindera` は `embed-*` cargo
feature ではなく、lindera がリリースごとに公開しているビルド済み辞書
アーカイブ（例: `lindera-ipadic-7.4.2.zip`）から辞書を読み込むため、
`ipadic`・`unidic`・`unidic-cwj`・`unidic-csj`・`sudachidict`・`jumandic` に加えて
`cc-cedict`（中国語）、`jieba`（中国語）、`ko-dic`（韓国語）の辞書も
カバーしています。lindera 6.1.0 から、ko-dic は
mecab-ko の左側の空白に対するペナルティを既定で適用するようになり、
`ko-dic` はこの既定のまま計測しています。lindera 7.0.0 は、6.2.0 より
MeCab に近い分かち書きをします。空白を lattice（ラティス）から外し、行の中で
`、` と `。` をまたいで文脈をつなぎ、未知語を MeCab と同じように作り、`・` で
未知語を区切ります。CC-CEDICT と Jieba の辞書も、新しいソースから作り直されて
います。これらのコーパスでのトークン数は、6.2.0 と比べて ipadic で +441、
unidic で +166、cc-cedict で -6、jieba で +13,958、ko-dic で -257 変わります。
lindera 7.4.0 は、これらのコーパスを 7.0.0 とまったく同じに分かち書きします。
7.0.0 で計測した 8 つの辞書のどれでも、両者は同じトークンを書き出します。
ここで計測した lindera 7.4.2 も同じです。そのリリースの 9 つの辞書のどれでも、
7.4.0 のリリースの辞書で動かした 7.4.0 と、これらのコーパスで同じトークンを
書き出します。

lindera の日本語の辞書は、元の辞書がそれぞれ違います。`unidic` は UniDic
2.1.2 です。`unidic-cwj` と `unidic-csj` は書き言葉（CWJ）と話し言葉（CSJ）の
UniDic 202512 で、NINJAL の full 版から作られています。`unidic-cwj` は `mecab`
の `unidic-cwj-202512` と同じ版で、このコーパスの 2,346 行のうち 4 行を
除いて同じ分かち書きをします。4 行のうち 2 行は、ハイフン（-）の並びの切り方
だけが違います。一致の表はほかの句読点と同じくこれを除くので、違う行を 2 行と数えます。
コーパスは書き言葉なので、`unidic-csj` が想定
する文章ではありません。`sudachidict` は small・core・notcore の 3 つの語彙を
含む SudachiDict 20260723（full 版）で、`sudachi` と `sudachi.rs` の辞書とは版
も語彙の範囲も違います。lindera は Sudachi の文字の定義を読みますが、入力の
正規化、カタカナや数字の連結、A/B/C の分割単位といった Sudachi のプラグイン
は動かしません。

lindera の `jumandic` は、MeCab 向けの JUMAN 辞書 mecab-jumandic 7.0-20130310
を、MeCab のリポジトリにある形のまま元にしており、`mecab` も同じソースを
読みます。ソースの `AuxV.csv` には、UTF-8 の文字の途中で終わる行が 6 行
あります。lindera は UTF-8 として読めない行を除き、`compile_all.sh` も、
MeCab が辞書をコンパイルする前に、ソースの写しからこれらの行を除きます。
こうして両者は同じ語を読みます。除かないと、MeCab はコーパスの 2 行で、
文字の途中で切れたトークンを出力します。除いた辞書では、両者はコーパスの
2,346 行のうち 25 行を除いて同じ分かち書きをします。そのうち 24 行は句読点の
切り方だけが違い（`。——` を 1 つのトークンにするか 2 つにするかと、ハイフンの
並び）、一致の表はほかの句読点と同じくこれを除くので、違う行を 1 行と数えます。
その 1 行では、MeCab がラテン文字の長い語の最初の 5 文字を 1 文字ずつ切ります。

`lindera (C)`・`lindera (Go)`・`lindera (Java)`・`lindera (.NET)`・
`lindera (Python)`・`lindera (PHP)`・`lindera (Ruby)` の行は、lindera 7.4.2 を
各バインディングから、`lindera` の `ipadic` の行と同じ辞書で動かします。
使うのは、lindera のリリースのアーカイブにある C API（Go のモジュールは
これを静的にリンクします）、Maven のパッケージ `dev.lindera:lindera`、NuGet の
パッケージ `Lindera`、PyPI のパッケージ `lindera`、lindera のリリースにある
PHP の拡張、RubyGems のパッケージ `lindera`（拡張をソースからビルドします）
です。C・Go・Java・.NET のバインディングは、7.4.2 では experimental です。
各ベンチは 1 行に 1 回 `tokenize_surfaces`（PHP では `tokenizeSurfaces`）を
呼び出します。これはトークンの表層形を返し、トークンの詳細（品詞や読み）は
読みません。`Segmenter::segment` を呼ぶ Rust の行も、詳細を読みません。その
ため、Rust の行との差は、テキストとトークンを言語の間で受け渡すといった、
バインディングの費用になります。日本語の表では、`lindera (C)` は Rust の行と
同じ速さで（差は両方の標準偏差の中に収まります）、ほかのバインディングは
8 %（Go）から 38 %（Java）遅くなります。
バインディングは Rust の crate とまったく同じに分かち書きします。それを一致の
表で示し、UD の表には載せません。

`mecab` と `mecab-ko` は、lindera の `ko-dic` の元になった mecab-ko-dic
2.1.1-20180720 も読みます。mecab-ko 0.996-ko-0.9.2 は、MeCab を韓国語向けに
直したものです。mecab-ko-dic の `dicrc` は、助詞などの品詞の左に空白がある
ときに連接コストを上げる `left-space-penalty-factor` を設定しており、これを
読むのは mecab-ko だけです。そのため mecab-ko は lindera の `ko-dic` とまったく
同じ分かち書きをし、本家の MeCab はこのコーパスの 3,967 行のうち 329 行で
違う分かち書きをします。`download_resources.sh` は mecab-ko のリリースの
アーカイブを取得して SHA-256 で照合し、`compile_all.sh` はそれをビルドして、
mecab-ko の `mecab-dict-index` で辞書を 1 回だけコンパイルします。本家の
MeCab の `mecab-dict-index` も同じファイルを書き出します。

`mecab` は UniDic を 2 つ計測しています。`unidic-cwj-3.1.1` は `vibrato`
の UniDic と同じ辞書で（vibrato が配布しているビルド済みの UniDic cwj
辞書はすべて 3.1.1 です）、`unidic-cwj-202512` は UniDic の最新版です。
`sudachi` と `sudachi.rs` は同じ SudachiDict v20261015 core 辞書を V1 形式で
読み込みます。Sudachi 0.8.2 と sudachi.rs 0.7.0 が読めるのは V1 形式だけです。
sudachi.rs 0.7 では、Java 版と結果をそろえるため解析の一部も変わっています。
どちらも、Sudachi の 3 つの分割モードのそれぞれで計測しています。A が最も短く、
C が最も長い単位（固有表現）で、B はその間です。たとえば「選挙 / 管理 / 委員 / 会」、
「選挙 / 管理 / 委員会」、「選挙管理委員会」と切ります。モードはベンチの引数で渡す
ので、どのモードも同じ実行ファイルと同じ辞書で動きます。sudachi.rs は、A と B の
モードでは、辞書の分割の情報も読み、選んだ経路の語をさらに分けます。この計測では、
C モードより 5〜6 % 遅く、Java 版のモードの差は 1 % 未満でした。
`vibrato` は他の Rust 製トークナイザと同じく、素の `cargo build --release`
でビルドしています。`kytea` と `vaporetto` が使う KyTea のモデル
`jp-0.4.7-5.mod` は元の URL から配布されなくなったため、
`download_resources.sh` は Wayback Machine に保存された写しを取得し、
SHA-256 で照合します。

`alyze` は turbopuffer のテキスト解析ライブラリです。kuromoji・nori・smartcn
の解析器は Elasticsearch が使う Lucene の解析器を移植したもので、ベンチは
Elasticsearch のフィルタの連鎖（`analyze`）ではなく、トークナイザ
（`tokenize`）を呼び出しています。kuromoji は `Mode::Normal`、nori は
`DecompoundMode::None` で計測しており、`lindera`・`mecab`・`vibrato` と
同じく複合語を分解しません（alyze の既定は `Mode::Search` と
`DecompoundMode::Discard` です）。どちらも既定の `discard_punctuation: true`
のままで、smartcn は句読点のトークンを常に出力します。alyze のベンチは、alyze
の想定どおりトークンのバッファを行をまたいで使い回します。一方、lindera の
`Segmenter::segment` は呼び出しごとにメモリを確保します。また、alyze の
kuromoji と nori はすべてのトークンの品詞や読みなどを作るのに対し、lindera
はトークンの詳細を必要になったときに読み込みます。`alyze (UAX #29)` は
alyze のルールベースの単語分割（辞書を使わない DFA）で、単語境界の間の区間を
すべて報告し、ベンチマークはそのうち単語らしい区間を数えます。英語では
基準となる値であり、litsea の学習済みの分かち書きと同じ条件の比較では
ありません。

`jieba-rs` 0.12.0 は jieba の Rust の実装です。ベンチは、jieba の `cut` の
既定と同じく、HMM を有効にして `cut` を呼び出します。検索の索引のために
重なる語を出力する `cut_all` と `cut_for_search` は計測していません。
jieba-rs は 2 つの辞書で計測しています。1 つは jieba-rs が埋め込む jieba の
既定の辞書 `dict.txt`（簡体字の 349,045 語）、もう 1 つは jieba が繁体字の
中国語向けに配る、jieba v0.42.1 の `dict.txt.big` です。コーパスも
UD_Chinese-PUD も繁体字です。`dict.txt.big` は、`dict.txt` の語を 1 語を
除いてすべて含み、さらに繁体字の形など 234,409 語を持ちます（們を含む語は
`dict.txt` では 1 語、`dict.txt.big` では 63 語）。`download_resources.sh` が
`dict.txt.big` を取得して SHA-256 で照合し、ベンチは `Jieba::with_dict` で
読み込みます。jieba-rs は、埋め込んだ辞書をその辞書のための作りで持ち、
ほかの辞書は汎用の作りで読み込みます。ベンチと同じくコーパスの最初の 1 周を
計る別のプログラムを 20 回ずつ交互に流すと、時間（中央値）は埋め込みの辞書に
比べて、`dict.txt.big` で 1.78 倍、`Jieba::with_dict` で読んだ `dict.txt`
（埋め込みの辞書と同じトークンを出します）で 1.47 倍でした。2 つの行の差の
大部分は、辞書の作りの違いによるものです。同じプロセスの 2 周目以降では、
`dict.txt.big` は同じ方法で読んだ `dict.txt` より遅くありませんでした。
HMM を無効にすると、埋め込みの辞書は持たない繁体字の語を 1 字ずつに分割する
（將相を將と相に分ける）ため、その設定は計測していません。

`kuromoji (Atilika)` は Atilika の Kuromoji
（`com.atilika.kuromoji:kuromoji-ipadic` 0.9.0）で、jar に同梱された IPADIC を
使います。ベンチは `new Tokenizer()` を呼び出し、トークンには句読点も含まれ
ます。`kuromoji (Lucene)` と `nori (Lucene)` は Apache Lucene 10.6.0 の日本語と
韓国語のトークナイザ（`lucene-analysis-kuromoji` と `lucene-analysis-nori`）で、
jar に mecab-ipadic-2.7.0-20070801 と mecab-ko-dic-2.1.1-20180720 が同梱されて
います。Lucene の既定（`SEARCH` と `DISCARD`）ではなく
`JapaneseTokenizer.Mode.NORMAL` と `KoreanTokenizer.DecompoundMode.NONE` で、
句読点を捨てて計測しています。これは alyze と同じ設定で、この設定では
Lucene と alyze は両方のコーパスで同じ分かち書きをします。どちらのベンチも、
Lucene の想定どおり 1 つのトークナイザをすべての行で使い回します。

辞書・モデルサイズ（Dictionary / Model Size）は、各トークナイザが実行時に
実際に開くファイルのディスク上のサイズであり、実行時のメモリ使用量では
ありません。開いたファイルは `strace` で確かめました。小さな設定ファイル
（MeCab の `mecabrc` と `dicrc`、lindera の `metadata.json` など）は含めて
いません。ディストリビューションによっては辞書と一緒に実行時には使われない
データが同梱されていますが、
それらは除外しています（例: MeCab の辞書ディレクトリに含まれる生の CSV 語彙
ソース、評価用データ、ライセンスファイル、コンパイル・学習専用の
`model.bin` や `*.def` ソース。Tagger 自身が開くのはコンパイル済みの
`sys.dic`/`matrix.bin`/`char.bin`/`unk.dic` のみです。jar の中の辞書は
圧縮された `.jar` ではなく展開後のファイル（`kuromoji (Atilika)` は `.bin`、
Lucene は `.dat`）で、vibrato の
`system.dic.zst` は実際にメモリ上に保持される展開後のサイズで計測して
います）。辞書を実行ファイルに埋め込むトークナイザは、埋め込んだデータの
サイズです。vaporetto はビルドスクリプトが KyTea のモデルから変換した
predictor、alyze はビルドスクリプトが alyze の GitHub リリースから取得して
SHA-256 で照合する辞書ファイル（アーカイブからライセンスと NOTICE を除いた
もの）、jieba-rs は `dict.txt` と HMM のモデル（`jieba-macros` の
`hmm.model`。jieba-rs のコンパイル時にマクロが表に変換する）です。jieba-rs の
`dict.txt.big` の行は、ベンチが開くそのファイルと、埋め込みの HMM のモデルの
合計です。1 MB は 1,048,576 バイトです。ピークメモリ（Peak Memory）は、
GNU time（`/usr/bin/time -v`）で各反復をラップして計測したベンチマークプロセス全体の
最大常駐セットサイズ（RSS）です。そのため、Speed が計測する分かち書き
ループだけでなく、辞書の読み込みも含まれます。全エンジンをこの方法で
計測しており、Java の 5 エンジンも Maven 自身のメモリが計上されないよう
`mvn exec:java` ではなく `java -cp` で直接起動しています。

ピークメモリは、プロセスが確保したメモリの量ではなく、物理メモリに載っていた
ページの量です。そのため、トークナイザによって意味が違います。RSS には、
プロセスが触れた、ファイルを写像したページも含まれます。辞書を `mmap` で読む
トークナイザ（lindera など）や、辞書を実行ファイルに埋め込むトークナイザ
（alyze と vaporetto）では、読んだ辞書のページも含まれます。このページは
ページキャッシュで、ほかのプロセスと共有でき、メモリが足りなくなればカーネル
が回収できます。Java で書かれたトークナイザは、JVM そのもののメモリと、GC が
管理するヒープを含み、ヒープの大きさは GC の設定と動きで決まります。
同じように、lindera の Java・.NET・Python・PHP・Ruby のバインディングの行は、
それぞれのランタイムやインタプリタのメモリを含みます。
トークナイザどうしを比べるときは、これらの違いに注意してください。

### 日本語（`wagahaiwa_nekodearu.txt`、372,573 文字）

| トークナイザ | バージョン | 辞書・モデル | 辞書・モデルサイズ | 速度 [chars/sec] | 標準偏差 | ピークメモリ |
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

### 韓国語（`mujeong.txt`、320,850 文字）

| トークナイザ | バージョン | 辞書・モデル | 辞書・モデルサイズ | 速度 [chars/sec] | 標準偏差 | ピークメモリ |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| litsea (korean) | 0.17.0 | korean.model | 0.1 MB | 25,802,613 | 1,466,282 | 4.2 MB |
| litsea (korean, two-stage) | 0.17.0 | korean_pos.model | 3.9 MB | 10,381,415 | 427,997 | 32.7 MB |
| mecab | thirdparty submodule | mecab-ko-dic 2.1.1-20180720 | 96.7 MB | 3,518,208 | 176,061 | 70.2 MB |
| lindera | 7.4.2 | ko-dic | 81.6 MB | 3,434,720 | 195,618 | 83.7 MB |
| alyze (nori) | 0.2.0 | mecab-ko-dic (embedded) | 43.2 MB | 2,532,907 | 109,634 | 47.9 MB |
| mecab-ko | 0.996-ko-0.9.2 | mecab-ko-dic 2.1.1-20180720 | 96.7 MB | 1,600,837 | 116,699 | 70.2 MB |
| nori (Lucene) | 10.6.0 | mecab-ko-dic (bundled) | 23.9 MB | 1,281,120 | 58,230 | 157.8 MB |

### 中国語（`rulin_waishi.txt`、328,153 文字）

| トークナイザ | バージョン | 辞書・モデル | 辞書・モデルサイズ | 速度 [chars/sec] | 標準偏差 | ピークメモリ |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| jieba-rs | 0.12.0 | dict.txt (embedded) | 5.3 MB | 43,856,941 | 1,982,356 | 44.0 MB |
| jieba-rs | 0.12.0 | dict.txt.big | 8.7 MB | 24,369,722 | 1,404,733 | 64.2 MB |
| litsea (chinese) | 0.17.0 | chinese.model | 2.2 MB | 19,698,972 | 1,030,495 | 20.9 MB |
| lindera | 7.4.2 | cc-cedict | 22.1 MB | 14,012,281 | 1,023,803 | 9.8 MB |
| lindera | 7.4.2 | jieba | 49.0 MB | 10,092,631 | 894,550 | 22.4 MB |
| litsea (chinese, two-stage) | 0.17.0 | chinese_pos.model | 11.4 MB | 8,358,399 | 250,211 | 88.9 MB |
| alyze (smartcn) | 0.2.0 | smartcn (embedded) | 4.5 MB | 5,108,592 | 281,409 | 22.0 MB |

### 英語（`pride_and_prejudice.txt`、677,531 文字）

| トークナイザ | バージョン | 辞書・モデル | 辞書・モデルサイズ | 速度 [chars/sec] | 標準偏差 | ピークメモリ |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| alyze (UAX #29) | 0.2.0 | - | - | 308,471,189 | 26,715,744 | 3.0 MB |
| litsea (english) | 0.17.0 | english.model | 0.3 MB | 27,671,518 | 1,513,904 | 5.7 MB |
| litsea (english, two-stage) | 0.17.0 | english_pos.model | 3.2 MB | 16,459,306 | 779,591 | 26.3 MB |

### タイ語（`phraratchaphongsawadan.txt`、333,568 文字）

| トークナイザ | バージョン | 辞書・モデル | 辞書・モデルサイズ | 速度 [chars/sec] | 標準偏差 | ピークメモリ |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| litsea (thai) | 0.17.0 | thai.model | 1.1 MB | 20,803,509 | 1,155,940 | 12.1 MB |
| litsea (thai, two-stage) | 0.17.0 | thai_pos.model | 4.1 MB | 11,388,728 | 561,080 | 27.9 MB |

### ベトナム語（`viet_nam_phong_tuc.txt`、528,883 文字）

| トークナイザ | バージョン | 辞書・モデル | 辞書・モデルサイズ | 速度 [chars/sec] | 標準偏差 | ピークメモリ |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| litsea (vietnamese) | 0.17.0 | vietnamese.model | 0.7 MB | 15,266,542 | 727,183 | 8.4 MB |
| litsea (vietnamese, two-stage) | 0.17.0 | vietnamese_pos.model | 2.3 MB | 10,423,947 | 398,427 | 16.6 MB |

### 漢文（`shiji.txt`、329,415 文字）

| トークナイザ | バージョン | 辞書・モデル | 辞書・モデルサイズ | 速度 [chars/sec] | 標準偏差 | ピークメモリ |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| litsea (classical chinese) | 0.17.0 | classical_chinese.model | 1.1 MB | 21,664,643 | 1,187,039 | 11.7 MB |
| litsea (classical chinese, two-stage) | 0.17.0 | classical_chinese_pos.model | 5.6 MB | 7,448,783 | 323,685 | 44.9 MB |

これらの数値は計測環境（CPU、メモリ帯域、OS スケジューラ、JIT/JVM の
ウォームアップ）に大きく依存するため、絶対的なベンチマークとしてでは
なく、同一の実行で一緒に計測されたトークナイザ間の比較にのみ使用して
ください。上記の手順どおり `./run_all.sh | tee ./results` と
`./stats.py < ./results` で再現できます。

## 分割の精度

2026-12-12 に上と同じ環境で、`./segment_all.sh` で計測しました。各トークナイザは、
速度の表と同じ実行ファイル・同じ設定で分かち書きします。`BENCH_TOKENS=<ファイル>` を
付けて実行すると、各ベンチは時間を測るループの後に入力をもう一度分かち書きして
トークンを書き出し、`segmentation.py` がそれを採点します。

この節で「トークナイザ」と書くときは、表の 1 行、つまりトークナイザと辞書・
モデル（と、分割モードなどの設定）の組み合わせを指します。「行」は、コーパスの
文章の行だけを指します。

トークンは、相手側のトークンとまったく同じ文字の範囲を覆うときに正解と数えます。
適合率はそのトークナイザのトークンに対する割合、再現率はリファレンス実装または
正解のデータのトークンに対する割合です。採点の前に、最初の文字が空白・句読点・
記号・制御文字のトークンを両側から除きます。これは Lucene の kuromoji と nori が
句読点を捨てるルールで、句読点を捨てるトークナイザと残すトークナイザを比べられる
ようにするためです。割合は小数第 2 位まで示し、100.00 と示すのは完全に一致した
ときだけです。100 % 未満で四捨五入すると 100.00 になる値は、99.99 と示します。

### 指標の読み方

この節の指標に詳しくない人に向けて、1 つの例文で読み方を説明します。正確な定義は、
下の各節にあります。

**正解のデータの単位**: 日本語の「単語」の切り方は辞書ごとに違い、どれか 1 つが
正しいわけではありません。日本語の正解のデータは、同じ文を 3 つの大きさの単位で
切ったものを持ち、大きい単位は小さい単位を丸ごと組み合わせたものです。例文
「国際連合で猫を見た。」の場合は次のとおりです。

| 単位 | 切り方 | どんな単位か |
| --- | --- | --- |
| 短単位 | 国際 / 連合 / で / 猫 / を / 見 / た / 。 | いちばん細かい単位 |
| 長単位 | 国際連合 / で / 猫 / を / 見 / た / 。 | 複合語などを 1 つにまとめた単位 |
| 文節 | 国際連合で / 猫を / 見た。 | 「ね」を挟める区切り（国際連合でね、猫をね、見たね） |

短単位で切る辞書（UniDic）も、もっと長く切る辞書（IPADIC、C モードの
Sudachi）も、この範囲のどこかで切っています。韓国語の表も同じように読めます。
形態素が小さい単位、語節（空白で区切られた単位）が大きい単位です。

**単位の F 値**: ある大きさの単位にどれだけ従って切れているかの点数です。
適合率は、トークナイザが出したトークンのうち、その単位と完全に一致したものの
割合（出したものの正確さ）で、再現率は、その単位のうち、トークナイザが当てた
ものの割合（取りこぼしの少なさ）です。F 値は 2 つをまとめた数で、両方が高いとき
だけ高くなります。「国際連合 / で / 猫 / を / 見 / た」と切るトークナイザは、
短単位では「国際連合」が正解（国際・連合）に無いので 76.9 % で、長単位では
100 % です。このように、F 値はどちらの基準に合わせた辞書かで変わり、低くても
誤りとは限りません。

**区切り**: 語と語の境目のことです。正解のデータから見ると、文字と文字の間は
3 種類に分かれます。

| 種類 | どこか | 上の例文では |
| --- | --- | --- |
| 切るべき所 | 長単位の区切り | 国際連合 / で / 猫 / を / 見 / た / 。 |
| どちらでもよい所 | 長単位の中にある、短単位の区切り | 国際 / 連合 |
| 切ってはいけない所 | 短単位の中 | 国 / 際、連 / 合 |

辞書の好みの違いが出るのは「どちらでもよい所」だけです（国際連合を 1 語にするか
2 語にするか）。ここで切っても切らなくても、区切りの指標の点数は下がりません。
「切るべき所」と「どちらでもよい所」を合わせて「切ってよい所」と呼びます。
区切りの指標は、次の所を 1 つずつ見ます。

| 指標 | どこを見るか | 何の割合か | 下がるのはどんなときか |
| --- | --- | --- | --- |
| 切ってよい所で切った割合（境界の適合率） | トークナイザが切った所 | 切ってよい所だったもの | 短単位の中で切ったとき |
| 切るべき所で切った割合（境界の再現率） | 切るべき所 | トークナイザが切っていたもの | 2 つの長単位をくっつけたとき |
| 切るべき所で切った割合（文節） | 切るべき所のうち、文節の区切り | トークナイザが切っていたもの | 2 つの文節をくっつけたとき |

「国際 / 連 / 合 / で / 猫 / を / 見 / た / 。」と切るトークナイザは、切った 8 か所の
うち 7 か所が正しいので、切ってよい所で切った割合は 87.5 % です。

| トークナイザが切った所 | 国際 / 連 | 連 / 合 | 合 / で | で / 猫 | 猫 / を | を / 見 | 見 / た | た / 。 |
| --- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| 切ってよい所か | ○ | **×** | ○ | ○ | ○ | ○ | ○ | ○ |

「国際連合で猫 / を / 見た / 。」と切るトークナイザは、切るべき 6 か所のうち
3 か所で切っているので、切るべき所で切った割合は 50 % です。6 か所のうち 2 か所は
文節の区切りで、そのうち 1 か所で切っているので、文節の割合も 50 % です。

| 切るべき所 | 国際連合 / で | で / 猫（文節） | 猫 / を | を / 見（文節） | 見 / た | た / 。 |
| --- | :---: | :---: | :---: | :---: | :---: | :---: |
| トークナイザが切ったか | **×** | **×** | ○ | ○ | **×** | ○ |

例文を 4 通りに切り、`segmentation.py` で採点した値です（%）。

| 切り方 | F 値（短単位） | 切ってよい所で切った割合 | F 値（長単位） | 切るべき所で切った割合 | 切るべき所で切った割合（文節） |
| --- | ---: | ---: | ---: | ---: | ---: |
| A: 国際 / 連合 / で / 猫 / を / 見 / た / 。 | 100.0 | 100.0 | 76.9 | 100.0 | 100.0 |
| B: 国際連合 / で / 猫 / を / 見 / た / 。 | 76.9 | 100.0 | 100.0 | 100.0 | 100.0 |
| C: 国際 / 連 / 合 / で / 猫 / を / 見 / た / 。 | 80.0 | 87.5 | 71.4 | 100.0 | 100.0 |
| D: 国際連合で猫 / を / 見た / 。 | 20.0 | 100.0 | 22.2 | 50.0 | 50.0 |

* A は短単位に、B は長単位に従います。F 値は基準によって分かれますが、どちらも
  切るべき所ですべて切り、切ってはいけない所では切らないので、どちらも正しく
  切れています。
* C は、切ってはいけない「連合」の途中で切るので、切ってよい所で切った割合が
  下がります。下の表では、`kytea` が「い / る」と切るため、ここが 91 % です。
* D は、切ってはいけない所では切らないので、切ってよい所で切った割合は 100 % です。
  その代わり、切るべき所の半分で切り忘れています。

「切ってよい所で切った割合」と「切るべき所で切った割合」がどちらも 100 % に近い
トークナイザは、辞書の基準が何であれ、短単位と長単位の間のどこかの細かさで
正しく切れています。この 2 つで、基準の違う辞書を公平に比べられます。2 つの
F 値は、トークナイザがどちらの基準に近いかを表します。韓国語では、語節の区切りが
切るべき所、語節の中の形態素の区切りがどちらでもよい所です。

「切るべき」「切ってはいけない」は、UD の基準での話です。UD が分ける所を、1 語と
して載せている辞書があります（IPADIC の「その他」「役に立つ」、`lindera` の
`sudachidict` の「法の支配」）。その中で切らないと、切るべき所で切った割合は
下がりますが、その辞書の基準では誤りではありません。

**一致の F 値**: 正解のデータの代わりに、同じ辞書のリファレンス実装（MeCab など）の
出力を正解とみなして計算した F 値です。100 % なら、両者は同じように切っています。
「違う行」は、速度の表のコーパスの行のうち、1 か所でも切り方が違う行の数です。
一致は、実装がリファレンス実装をどれだけ忠実に再現しているかを表すもので、切り方が
正しいかは表しません。

### リファレンス実装との一致

同じ辞書またはモデルを読むトークナイザを、そのリファレンス実装と、速度の表の
コーパスで比べます。一致は、実装がリファレンス実装をどれだけ再現しているかを示すもので、
分かち書きが正しいかは示しません。`kuromoji (Lucene)` と `alyze (kuromoji)`、
`nori (Lucene)` と `alyze (nori)`、`ko-dic` の `lindera` と `mecab-ko` は、
それぞれ同じトークンを書き出します。`lindera` の `ipadic` は、`mecab` が読む IPADIC と同じ版の後の
アーカイブ（`mecab-ipadic-2.7.0-20250920`。`mecab` は 2.7.0-20070801）から
作られています。vibrato のリリースノートによると、`ipadic-mecab-2.7.0` は
IPADIC v2.7.0 から作られています。`lindera` の `sudachidict` は `sudachi` と
比べません。`lindera` の `sudachidict` は small・core・notcore の語彙を持つ
SudachiDict 20260723 で、Sudachi の分割モードを使わずに分割します。一方
`sudachi` は 20261015 の core の辞書を読み、それぞれの分割モードで分割します。
`sudachi.rs` は、同じモードの `sudachi` と比べます。`lindera` の `jumandic` は、
同じソースから作った mecab-jumandic を読む `mecab` と比べます。lindera の
バインディングは、その Rust のコードと辞書を使う `lindera` の `ipadic` の行と
比べます。表は一致の F 値の高い順に並べます。

#### IPADIC（リファレンス実装: mecab、ipadic 2.7.0）

| トークナイザ | 辞書・モデル | 一致の F 値 [%] | 違う行 |
| --- | --- | ---: | ---: |
| vibrato | ipadic-mecab-2.7.0 | 99.99 | 2,346 行中 1 行 |
| lindera | ipadic | 99.96 | 2,346 行中 30 行 |
| kuromoji (Lucene) | ipadic (bundled) | 99.41 | 2,346 行中 398 行 |
| alyze (kuromoji) | ipadic (embedded) | 99.41 | 2,346 行中 398 行 |
| kuromoji (Atilika) | ipadic (bundled) | 99.34 | 2,346 行中 426 行 |

#### UniDic CWJ 3.1.1（リファレンス実装: mecab、unidic-cwj-3.1.1）

| トークナイザ | 辞書・モデル | 一致の F 値 [%] | 違う行 |
| --- | --- | ---: | ---: |
| vibrato | unidic-cwj-3.1.1 | 99.98 | 2,346 行中 6 行 |
| vibrato | unidic-cwj-3.1.1+compact-dual | 99.97 | 2,346 行中 15 行 |

#### UniDic CWJ 202512（リファレンス実装: mecab、unidic-cwj-202512）

| トークナイザ | 辞書・モデル | 一致の F 値 [%] | 違う行 |
| --- | --- | ---: | ---: |
| lindera | unidic-cwj | 99.99 | 2,346 行中 2 行 |

#### JUMAN 辞書 7.0-20130310（リファレンス実装: mecab、jumandic 7.0-20130310）

| トークナイザ | 辞書・モデル | 一致の F 値 [%] | 違う行 |
| --- | --- | ---: | ---: |
| lindera | jumandic | 99.99 | 2,346 行中 1 行 |

#### mecab-ko-dic 2.1.1（リファレンス実装: mecab-ko、mecab-ko-dic 2.1.1-20180720）

| トークナイザ | 辞書・モデル | 一致の F 値 [%] | 違う行 |
| --- | --- | ---: | ---: |
| lindera | ko-dic | 100.00 | 3,967 行中 0 行 |
| nori (Lucene) | mecab-ko-dic (bundled) | 99.80 | 3,967 行中 132 行 |
| alyze (nori) | mecab-ko-dic (embedded) | 99.80 | 3,967 行中 132 行 |
| mecab | mecab-ko-dic 2.1.1-20180720 | 99.50 | 3,967 行中 329 行 |

#### SudachiDict 20261015 core、A モード（リファレンス実装: sudachi (mode A)、sudachi-dictionary-20261015-core）

| トークナイザ | 辞書・モデル | 一致の F 値 [%] | 違う行 |
| --- | --- | ---: | ---: |
| sudachi.rs (mode A) | sudachi-dictionary-20261015-core | 99.73 | 2,346 行中 192 行 |

#### SudachiDict 20261015 core、B モード（リファレンス実装: sudachi (mode B)、sudachi-dictionary-20261015-core）

| トークナイザ | 辞書・モデル | 一致の F 値 [%] | 違う行 |
| --- | --- | ---: | ---: |
| sudachi.rs (mode B) | sudachi-dictionary-20261015-core | 99.73 | 2,346 行中 192 行 |

#### SudachiDict 20261015 core、C モード（リファレンス実装: sudachi (mode C)、sudachi-dictionary-20261015-core）

| トークナイザ | 辞書・モデル | 一致の F 値 [%] | 違う行 |
| --- | --- | ---: | ---: |
| sudachi.rs (mode C) | sudachi-dictionary-20261015-core | 99.73 | 2,346 行中 192 行 |

#### KyTea model jp-0.4.7-5（リファレンス実装: kytea、jp-0.4.7-5.mod）

| トークナイザ | 辞書・モデル | 一致の F 値 [%] | 違う行 |
| --- | --- | ---: | ---: |
| vaporetto | kytea jp-0.4.7-5.mod | 99.96 | 2,346 行中 47 行 |

#### lindera のバインディング、IPADIC（リファレンス実装: lindera、ipadic）

| トークナイザ | 辞書・モデル | 一致の F 値 [%] | 違う行 |
| --- | --- | ---: | ---: |
| lindera (C) | ipadic | 100.00 | 2,346 行中 0 行 |
| lindera (Go) | ipadic | 100.00 | 2,346 行中 0 行 |
| lindera (Java) | ipadic | 100.00 | 2,346 行中 0 行 |
| lindera (.NET) | ipadic | 100.00 | 2,346 行中 0 行 |
| lindera (Python) | ipadic | 100.00 | 2,346 行中 0 行 |
| lindera (PHP) | ipadic | 100.00 | 2,346 行中 0 行 |
| lindera (Ruby) | ipadic | 100.00 | 2,346 行中 0 行 |

### Universal Dependencies との比較

正解のデータは、[Universal Dependencies](https://universaldependencies.org/)
（UD）の r2.19 の treebank です。並行 treebank の
[UD_Japanese-PUD](https://github.com/UniversalDependencies/UD_Japanese-PUD)、
[UD_Chinese-PUD](https://github.com/UniversalDependencies/UD_Chinese-PUD)、
[UD_English-PUD](https://github.com/UniversalDependencies/UD_English-PUD)、
[UD_Thai-PUD](https://github.com/UniversalDependencies/UD_Thai-PUD) の
評価用データ（各 1,000 文、ニュースと Wikipedia の文、CC BY-SA 3.0）、
[UD_Korean-Kaist](https://github.com/UniversalDependencies/UD_Korean-Kaist) の
評価用データ（ニュース・小説・学術の 2,287 文、CC BY-SA 4.0）、
[UD_Vietnamese-TueCL](https://github.com/UniversalDependencies/UD_Vietnamese-TueCL)
の評価用データ（OPUS の字幕・講演・教育動画の 100 文、CC BY-SA 4.0）、
[UD_Classical_Chinese-TueCL](https://github.com/UniversalDependencies/UD_Classical_Chinese-TueCL)
の評価用データ（荘子の逍遙遊の 100 文、CC BY-SA 4.0）を使います。
`./download_resources.sh` が取得し、このリポジトリには含めていません。どれも、
litsea のモデル（UD Japanese-GSD、Korean-GSD、Chinese-GSD と GSDSimp、
English-EWT、Thai-TUD、Vietnamese-VTB、Classical_Chinese-Kyoto で学習）と、
lindera の jieba の辞書（UD Chinese-GSD と GSDSimp で学習）の学習データには
含まれていません。ただし、litsea の文書は UD_Vietnamese-TueCL での値を載せて
おり、VTB の dev を学習に入れたベトナム語のモデルと入れないモデルを、その上で
比べています。

UD の単位は統語上の語で、語の分け方の細部は言語ごとの文書に任せています（UD の
[分割の指針](https://universaldependencies.org/u/overview/tokenization.html)）。
すべてのトークナイザを、その言語の UD のデータが持つ層で採点し、分割の基準が違う
トークナイザどうしも同じデータで読めるようにします。日本語（短単位・長単位・
文節）と韓国語（形態素・語節）の層は細かい順に並び、ある層の単位は、より細かい
層の単位を丸ごと組み合わせたものです。各層を、単位と区切りで採点します。

* 単位の F 値: トークナイザがその層の基準にどれだけ従っているか。違う基準で分割
  するトークナイザは、その層の点数が低くなります。どのトークナイザがどの基準で
  分割するかは、下の注記に書きます。
* 切ってよい所で切った割合（最も細かい層の境界の適合率）: トークナイザが切った
  所（文の中にあるトークンの端）のうち、その層の区切りでもあるものの割合です。
  その層の単位の中を切ると下がります。
* 切るべき所で切った割合（それより粗い層の境界の再現率）: その層の区切りのうち、
  どのトークンにもまたがれていないものの割合です。その層の単位をまたいで
  まとめると下がります。トークンの端があるかではなく、またぐトークンがあるかで
  数えるので、句読点を捨てるトークナイザが、その隣の区切りで損をすることは
  ありません。

境界の適合率と再現率は、ふつうは同じ分割に対して両方を取ります。最も細かい層の
適合率と、粗い層の再現率を組み合わせるのは、この比較のためのものです。切った所が
すべて短単位の区切りで、長単位の区切りのすべてで切るトークナイザは、基準が
何であれ、短単位と長単位の間の細かさで分割しています。粗い層の適合率と、文節の
F 値は載せません。どのトークナイザもこれらの層より細かく切るので、これらの値は
誤りではなく、どこまで細かく切るかを表すだけだからです。層が 1 つの中国語・
タイ語・ベトナム語・漢文と、語とトークンを持つ英語は、UD の語の適合率・
再現率・F 値で示します。

表は、最初の層（短単位・形態素・語）の F 値の高い順に並べます。これはその層の
基準に近い順で、優劣の順位ではありません。日本語と韓国語で、基準の違う
トークナイザどうしを比べるときは、「切ってよい所で切った割合」と「切るべき所で
切った割合」を見てください。

* 日本語: UD の日本語は、現代日本語書き言葉均衡コーパス（BCCWJ）と同じく、
  短単位・長単位・文節の 3 つの層で分割されています
  （[UD_Japanese-GSD の README](https://github.com/UniversalDependencies/UD_Japanese-GSD/blob/r2.19/README.md)）。
  * UD の語は短単位で、数詞を 1 語にまとめています。そのため採点の前に、数字
    だけのトークンが続くところを両側で 1 語にまとめます。UniDic を使う
    トークナイザ、litsea、Sudachi の A モードは短単位に従います（A モードは
    98.5〜98.7 %）。`kytea` と `vaporetto`（同じ KyTea のモデル）は、さらに活用語の
    語幹と語尾を分けます。IPADIC を使うトークナイザと `rust-tinysegmenter` は
    IPADIC の単位、Sudachi の B・C モードはより長い単位（C は固有表現の単位）、
    `lindera` の `sudachidict` は Sudachi の分割モードを持たない SudachiDict の
    語彙で分割します。JUMAN 辞書を使うトークナイザは JUMAN の単位で分割します。
    JUMAN の単位では、動詞の過去の「た」と「て」は活用した動詞の語尾で、「な」と
    「に」はナ形容詞の語尾です。そのため、26,168 個のトークンのうち 2,033 個が
    長単位の区切りをまたぎ、その多くは「し / た」「し / て」「い / た」「的 / な」
    です。この辞書では、`mecab` と `lindera` はこれらの文に同じトークンを
    書き出します。
  * 長単位は、各語の MISC の `LUWBILabel` から組み立てます。組み立てた長単位は、
    同じ文の長単位版である
    [UD_Japanese-PUDLUW](https://github.com/UniversalDependencies/UD_Japanese-PUDLUW)
    の語と一致します。長単位に従うトークナイザはありません。
  * 文節の区切り（MISC の `BunsetuBILabel`）は、どれも長単位と短単位の区切りでも
    あります。除くトークンはどの区切りもまたがず、区切りは採点するトークンの
    ものだけを数えます。
  * `kytea`、`vaporetto`、`rust-tinysegmenter` 以外のトークナイザは、切ってよい所で
    切った割合が 98.7 % 以上です。切るべき所で切った割合は、JUMAN 辞書を使う 2 つ
    （90.5 %）を除くトークナイザが長単位で 98.8 % 以上、どのトークナイザも文節
    （8,972 か所の区切り）で 98.7 % 以上です。IPADIC や JUMAN 辞書を使うトークナイザと
    Sudachi の B・C モードの短単位の F 値が低いのは、単位が長いためで、切っては
    いけない所で切るためではありません。`kytea` と `vaporetto` は
    短単位の中を切り（い / る）、`rust-tinysegmenter` は両方で下がります。文節を
    またぐトークンの多くは、2 つの文節の語をつなげた IPADIC の連語の項目（役に立つ、
    として）と、`lindera` の `sudachidict` の固有表現や慣用句（法の支配、トロイの
    木馬）です。
  * `lindera` の `ipadic` が `mecab` より高いのは、lindera が 7.0.0 から未知語を `・` で
    区切り、正解のデータもカタカナの名前をそこで分ける（コリ・シューマン）ためです。
    MeCab は、IPADIC の `char.def` が `・` をカタカナの分類に入れているので、
    そうした名前を 1 つの未知語にします。`lindera` と `vibrato` の分割が違う
    106 か所のうち 104 か所が、そうした名前です。
* 韓国語: UD_Korean-Kaist の語は、句読点を切り離した語節（空白で区切られた
  単位）で、litsea は語節を出力し、ほかのトークナイザは形態素を出力します。形態素は、
  各語の見出し語を `+` で分けたものです（조약에 = 조약+에）。形態素は基本形で書かれて
  いるので、つなげても元の語に戻らない語（의해 = 의하+어）は、形態素の採点から
  両側で除きます。採点するのは 28,366 語のうち 23,517 語（82.9 %）で、除く語の
  中の区切りは数えません。切ってよい所で切った割合は、mecab-ko-dic を使う
  トークナイザが 97.6 % で、litsea は約 48,000 か所のうち 1〜2 か所だけが外れます。
  切るべき所（語節の区切り）では、どのトークナイザもすべて切っています。文は PUD の
  文とは別のものです。UD_Korean-PUD は使いません。指定詞や一部の語尾・複合名詞を
  語節から分けるので（수준이지만 = 수준 + 이지만）、句読点でない語のうち語節と
  一致するのは 69.4 % だけで、残りも形態素ではありません。
* 中国語: UD_Chinese-PUD は繁体字で、Google が注釈を付けました。UD の
  [中国語の分割の文書](https://universaldependencies.org/zh/tokenization.html)
  には、この treebank の分割の基準の説明がありません。litsea と `lindera` の
  `jieba` は、同じく Google が注釈を付けた UD Chinese-GSD と、同じ文を簡体字で
  書いた GSDSimp で学習しています。
  CC-CEDICT は分割の基準を持たない語の一覧で、smartcn は簡体字専用です。
  jieba-rs が埋め込む jieba の `dict.txt` は簡体字で、`dict.txt.big` はその語の
  繁体字の形などを足したものです。
* 英語: UD の[英語の文書](https://universaldependencies.org/en/index.html)は、
  縮約（do + n't、's）と、ハイフンでつないだ語の多く（search、-、engine）を
  語に分け、略語（U.S.）は分けません。「F 値」の列はこの語で、「F 値（トークン）」
  の列は分ける前のトークン（don't）で採点します。後者は UAX #29 の分け方です。
* タイ語: UD_Thai-PUD の語は空白を含まず、句の間の空白は語ではありません。
  litsea は空白を 1 つのトークンとして出し、それは句読点と同じく除きます。
  UD Thai-TUD で学習した litsea のタイ語のモデルは、PUD の
  語より細かく切ります。採点するトークンは 23,652 と 23,473 で、正解の
  22,046 語より多く、そのため適合率が再現率より低くなります。litsea の文書も、
  PUD で同じ傾向を報告しています。
* ベトナム語: UD のベトナム語は語の中の音節の間にも空白を書くので、語が空白を
  含むことがあります（thức ăn）。UD_Vietnamese-TueCL の採点する 1,669 語の
  うち 375 語がそうです。litsea は、空白ごとに、そこで語が終わるかを決めます。
  評価用データは小さく、2 つの行の差は一致した語にして 4 語（1,458 語と
  1,462 語）です。行の間の 0.数ポイントの差は、ばらつきの範囲です。
* 漢文: UD の漢文の語は、ほぼすべてが 1 字です。句読点の無い
  UD_Classical_Chinese-TueCL の 648 語のうち 631 語が 1 字で、1 字ずつ切る
  だけでも F 値は 96.04 %（適合率 94.74 %、再現率 97.38 %）になります。2 つの
  行の差は、一致した語にして 4 語（630 語と 634 語）です。
  UD_Classical_Chinese-Kyoto の評価用データは使いません。litsea のモデルが
  学習した train と同じ作品を含むので、精度を高く見せてしまうためです。

#### 日本語、UD_Japanese-PUD r2.19（短単位、長単位、文節）

| トークナイザ | 辞書・モデル | F 値（短単位） [%] | 切ってよい所で切った割合 [%] | F 値（長単位） [%] | 切るべき所で切った割合 [%] | 切るべき所で切った割合（文節） [%] |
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

#### 韓国語、UD_Korean-Kaist r2.19 test（形態素、語節）

| トークナイザ | 辞書・モデル | F 値（形態素） [%] | 切ってよい所で切った割合 [%] | F 値（語節） [%] | 切るべき所で切った割合 [%] |
| --- | --- | ---: | ---: | ---: | ---: |
| nori (Lucene) | mecab-ko-dic (bundled) | 92.80 | 97.61 | 18.25 | 100.00 |
| alyze (nori) | mecab-ko-dic (embedded) | 92.80 | 97.61 | 18.25 | 100.00 |
| mecab-ko | mecab-ko-dic 2.1.1-20180720 | 92.79 | 97.61 | 18.24 | 100.00 |
| lindera | ko-dic | 92.79 | 97.61 | 18.24 | 100.00 |
| mecab | mecab-ko-dic 2.1.1-20180720 | 92.71 | 97.58 | 18.24 | 100.00 |
| litsea (korean) | korean.model | 18.15 | 99.99 | 99.99 | 100.00 |
| litsea (korean, two-stage) | korean_pos.model | 18.15 | 99.99 | 99.99 | 100.00 |

#### 中国語、UD_Chinese-PUD r2.19（繁体字）

| トークナイザ | 辞書・モデル | 適合率 [%] | 再現率 [%] | F 値 [%] |
| --- | --- | ---: | ---: | ---: |
| litsea (chinese, two-stage) | chinese_pos.model | 85.07 | 88.31 | 86.66 |
| litsea (chinese) | chinese.model | 85.05 | 88.15 | 86.57 |
| lindera | jieba | 82.53 | 88.80 | 85.55 |
| jieba-rs | dict.txt.big | 83.69 | 77.95 | 80.72 |
| lindera | cc-cedict | 79.37 | 81.69 | 80.51 |
| jieba-rs | dict.txt (embedded) | 76.29 | 73.54 | 74.89 |
| alyze (smartcn) | smartcn (embedded) | 43.29 | 61.47 | 50.80 |

#### 英語、UD_English-PUD r2.19

| トークナイザ | 辞書・モデル | 適合率 [%] | 再現率 [%] | F 値 [%] | F 値（トークン） [%] |
| --- | --- | ---: | ---: | ---: | ---: |
| litsea (english, two-stage) | english_pos.model | 99.85 | 99.84 | 99.85 | 99.10 |
| litsea (english) | english.model | 99.79 | 99.75 | 99.77 | 99.03 |
| alyze (UAX #29) | - | 98.70 | 98.66 | 98.68 | 99.34 |

#### タイ語、UD_Thai-PUD r2.19

| トークナイザ | 辞書・モデル | 適合率 [%] | 再現率 [%] | F 値 [%] |
| --- | --- | ---: | ---: | ---: |
| litsea (thai, two-stage) | thai_pos.model | 77.48 | 82.49 | 79.91 |
| litsea (thai) | thai.model | 76.90 | 82.50 | 79.61 |

#### ベトナム語、UD_Vietnamese-TueCL r2.19 test

| トークナイザ | 辞書・モデル | 適合率 [%] | 再現率 [%] | F 値 [%] |
| --- | --- | ---: | ---: | ---: |
| litsea (vietnamese, two-stage) | vietnamese_pos.model | 85.05 | 87.60 | 86.30 |
| litsea (vietnamese) | vietnamese.model | 84.97 | 87.36 | 86.14 |

#### 漢文、UD_Classical_Chinese-TueCL r2.19 test

| トークナイザ | 辞書・モデル | 適合率 [%] | 再現率 [%] | F 値 [%] |
| --- | --- | ---: | ---: | ---: |
| litsea (classical chinese, two-stage) | classical_chinese_pos.model | 96.21 | 97.84 | 97.02 |
| litsea (classical chinese) | classical_chinese.model | 95.89 | 97.22 | 96.55 |

## ライセンス

以下のいずれかのライセンスの下で提供されます。

* Apache License, Version 2.0
  ([LICENSE-APACHE](LICENSE-APACHE) または
  <http://www.apache.org/licenses/LICENSE-2.0>)
* MIT license
  ([LICENSE-MIT](LICENSE-MIT) または <http://opensource.org/licenses/MIT>)

どちらを選択するかは自由です。

`thirdparty` 配下のソフトウェアについては、各ソフトウェアのライセンス
条項に従ってください。

## コントリビューション

特に明示しない限り、Apache-2.0 ライセンスに定義されるとおり、あなたが
本成果物への取り込みを意図して提出したコントリビューションは、追加の
条項や条件なしに、上記のデュアルライセンスの下で提供されるものとします。
