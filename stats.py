#!/usr/bin/env python3

from __future__ import annotations

import collections
import math
import re
import sys


CORPUS_JA = './resources/wagahaiwa_nekodearu.txt'
CORPUS_KO = './resources/mujeong.txt'
CORPUS_ZH = './resources/rulin_waishi.txt'
CORPUS_EN = './resources/pride_and_prejudice.txt'
CORPUS_TH = './resources/phraratchaphongsawadan.txt'
CORPUS_VI = './resources/viet_nam_phong_tuc.txt'
CORPUS_LZH = './resources/shiji.txt'

RE_DICT = [
    ('kytea', re.compile(r'Elapsed-kytea: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('vaporetto', re.compile(r'Elapsed-vaporetto: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('mecab-ipadic-2_7_0', re.compile(r'Elapsed-mecab-ipadic-2_7_0: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('mecab-unidic-3_1_1', re.compile(r'Elapsed-mecab-unidic-3_1_1: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('mecab-unidic-202512', re.compile(r'Elapsed-mecab-unidic-202512: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('mecab-jumandic-7_0', re.compile(r'Elapsed-mecab-jumandic-7_0: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('mecab-ko-dic-2_1_1', re.compile(r'Elapsed-mecab-ko-dic-2_1_1: ([0-9\.]+) \[sec\]'), CORPUS_KO),
    ('mecab-ko-ko-dic-2_1_1', re.compile(r'Elapsed-mecab-ko-ko-dic-2_1_1: ([0-9\.]+) \[sec\]'), CORPUS_KO),
    ('kuromoji', re.compile(r'Elapsed-kuromoji: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('lucene-kuromoji', re.compile(r'Elapsed-lucene-kuromoji: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('lucene-nori', re.compile(r'Elapsed-lucene-nori: ([0-9\.]+) \[sec\]'), CORPUS_KO),
    ('lindera-ipadic', re.compile(r'Elapsed-lindera-ipadic: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('lindera-unidic', re.compile(r'Elapsed-lindera-unidic: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('lindera-sudachidict', re.compile(r'Elapsed-lindera-sudachidict: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('lindera-unidic-cwj', re.compile(r'Elapsed-lindera-unidic-cwj: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('lindera-unidic-csj', re.compile(r'Elapsed-lindera-unidic-csj: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('lindera-jumandic', re.compile(r'Elapsed-lindera-jumandic: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('lindera-cc-cedict', re.compile(r'Elapsed-lindera-cc-cedict: ([0-9\.]+) \[sec\]'), CORPUS_ZH),
    ('lindera-jieba', re.compile(r'Elapsed-lindera-jieba: ([0-9\.]+) \[sec\]'), CORPUS_ZH),
    ('lindera-ko-dic', re.compile(r'Elapsed-lindera-ko-dic: ([0-9\.]+) \[sec\]'), CORPUS_KO),
    ('lindera-c', re.compile(r'Elapsed-lindera-c: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('lindera-go', re.compile(r'Elapsed-lindera-go: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('lindera-java', re.compile(r'Elapsed-lindera-java: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('lindera-dotnet', re.compile(r'Elapsed-lindera-dotnet: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('lindera-python', re.compile(r'Elapsed-lindera-python: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('lindera-php', re.compile(r'Elapsed-lindera-php: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('lindera-ruby', re.compile(r'Elapsed-lindera-ruby: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('sudachi-a', re.compile(r'Elapsed-sudachi-a: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('sudachi-b', re.compile(r'Elapsed-sudachi-b: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('sudachi-c', re.compile(r'Elapsed-sudachi-c: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('sudachi.rs-a', re.compile(r'Elapsed-sudachi\.rs-a: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('sudachi.rs-b', re.compile(r'Elapsed-sudachi\.rs-b: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('sudachi.rs-c', re.compile(r'Elapsed-sudachi\.rs-c: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('rust-tinysegmenter', re.compile(r'Elapsed-rust-tinysegmenter: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('litsea-japanese', re.compile(r'Elapsed-litsea-japanese: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('litsea-korean', re.compile(r'Elapsed-litsea-korean: ([0-9\.]+) \[sec\]'), CORPUS_KO),
    ('litsea-chinese', re.compile(r'Elapsed-litsea-chinese: ([0-9\.]+) \[sec\]'), CORPUS_ZH),
    ('litsea-japanese-two-stage', re.compile(r'Elapsed-litsea-japanese-two-stage: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('litsea-korean-two-stage', re.compile(r'Elapsed-litsea-korean-two-stage: ([0-9\.]+) \[sec\]'), CORPUS_KO),
    ('litsea-chinese-two-stage', re.compile(r'Elapsed-litsea-chinese-two-stage: ([0-9\.]+) \[sec\]'), CORPUS_ZH),
    ('litsea-english', re.compile(r'Elapsed-litsea-english: ([0-9\.]+) \[sec\]'), CORPUS_EN),
    ('litsea-english-two-stage', re.compile(r'Elapsed-litsea-english-two-stage: ([0-9\.]+) \[sec\]'), CORPUS_EN),
    ('litsea-thai', re.compile(r'Elapsed-litsea-thai: ([0-9\.]+) \[sec\]'), CORPUS_TH),
    ('litsea-thai-two-stage', re.compile(r'Elapsed-litsea-thai-two-stage: ([0-9\.]+) \[sec\]'), CORPUS_TH),
    ('litsea-vietnamese', re.compile(r'Elapsed-litsea-vietnamese: ([0-9\.]+) \[sec\]'), CORPUS_VI),
    ('litsea-vietnamese-two-stage', re.compile(r'Elapsed-litsea-vietnamese-two-stage: ([0-9\.]+) \[sec\]'), CORPUS_VI),
    ('litsea-classical-chinese', re.compile(r'Elapsed-litsea-classical-chinese: ([0-9\.]+) \[sec\]'), CORPUS_LZH),
    ('litsea-classical-chinese-two-stage', re.compile(r'Elapsed-litsea-classical-chinese-two-stage: ([0-9\.]+) \[sec\]'), CORPUS_LZH),
    ('vibrato-ipadic-mecab-2_7_0', re.compile(r'Elapsed-vibrato-ipadic-mecab-2_7_0: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('vibrato-unidic-cwj-3_1_1', re.compile(r'Elapsed-vibrato-unidic-cwj-3_1_1: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('vibrato-unidic-cwj-3_1_1+compact-dual', re.compile(r'Elapsed-vibrato-unidic-cwj-3_1_1\+compact-dual: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('alyze-kuromoji', re.compile(r'Elapsed-alyze-kuromoji: ([0-9\.]+) \[sec\]'), CORPUS_JA),
    ('alyze-nori', re.compile(r'Elapsed-alyze-nori: ([0-9\.]+) \[sec\]'), CORPUS_KO),
    ('alyze-smartcn', re.compile(r'Elapsed-alyze-smartcn: ([0-9\.]+) \[sec\]'), CORPUS_ZH),
    ('alyze-uax29', re.compile(r'Elapsed-alyze-uax29: ([0-9\.]+) \[sec\]'), CORPUS_EN),
    ('jieba-rs', re.compile(r'Elapsed-jieba-rs: ([0-9\.]+) \[sec\]'), CORPUS_ZH),
    ('jieba-rs-big', re.compile(r'Elapsed-jieba-rs-big: ([0-9\.]+) \[sec\]'), CORPUS_ZH),
]

RSS_RE = re.compile(r'MaxRSS-([A-Za-z0-9_.+\-]+): ([0-9]+) \[KB\]')


def count_chars(corpus: str) -> int:
    n_chars = 0
    with open(corpus) as fp:
        for line in fp:
            n_chars += len(line.rstrip('\n'))
    return n_chars


def mean_std(n_chars: int, times: list[float]) -> (float, float):
    speeds = [n_chars / time for time in times]
    mean = sum(speeds) / len(speeds)
    dist = sum((speed - mean) ** 2 for speed in speeds) / len(speeds)
    return mean, math.sqrt(dist)


def simple_mean_std(values: list[float]) -> (float, float):
    mean = sum(values) / len(values)
    dist = sum((value - mean) ** 2 for value in values) / len(values)
    return mean, math.sqrt(dist)


def _main():
    n_chars = {corpus: count_chars(corpus) for _, _, corpus in RE_DICT}
    times = collections.defaultdict(list)
    rss_kb = collections.defaultdict(list)
    for line in sys.stdin:
        for name, r, _ in RE_DICT:
            m = r.match(line)
            if m is not None:
                times[name].append(float(m.group(1)))
                break

        m = RSS_RE.match(line)
        if m is not None:
            rss_kb[m.group(1)].append(float(m.group(2)))

    # The first trial should be ignored
    # to avoid unfair results due to lazy loading.
    for name, _, _ in RE_DICT:
        times[name] = times[name][1:]
        rss_kb[name] = rss_kb[name][1:]

    for name, _, corpus in RE_DICT:
        mean, std = mean_std(n_chars[corpus], times[name])
        if rss_kb[name]:
            rss_mean, rss_std = simple_mean_std(rss_kb[name])
            print(f'{name} {mean} {std} {rss_mean} {rss_std}')
        else:
            print(f'{name} {mean} {std}')


if __name__ == '__main__':
    _main()
