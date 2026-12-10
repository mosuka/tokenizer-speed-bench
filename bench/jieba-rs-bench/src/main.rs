use std::io::BufRead;
use std::io::Write;

use jieba_rs::Jieba;

/// The dictionary from the first argument (none for the embedded one, `big`
/// for jieba's dict.txt.big, which download_resources.sh fetches next to this
/// bench), and the name of the series it gives, as run_all.sh and stats.py
/// use it.
fn jieba() -> (Jieba, &'static str) {
    match std::env::args().nth(1).as_deref() {
        // The embedded dictionary, jieba's dict.txt, in jieba-rs's static
        // layout for it.
        None => (Jieba::new(), "jieba-rs"),
        // Another dictionary is read into jieba-rs's generic, dynamic layout.
        Some("big") => {
            let path = concat!(env!("CARGO_MANIFEST_DIR"), "/dict.txt.big");
            let mut reader = std::io::BufReader::new(std::fs::File::open(path).unwrap());
            (Jieba::with_dict(&mut reader).unwrap(), "jieba-rs-big")
        }
        Some(other) => panic!("unknown dictionary {other:?}: use no argument or big"),
    }
}

fn main() {
    let (jieba, series) = jieba();

    let lines: Vec<_> = std::io::stdin()
        .lock()
        .lines()
        .map(|line| line.unwrap())
        .collect();
    let mut n_words = 0;

    // `cut` with the HMM on, as jieba's `cut` defaults to: the runs of
    // characters that the dictionary does not cover are segmented by the HMM.
    let start = std::time::Instant::now();

    for line in &lines {
        n_words += jieba.cut(line, true).len();
    }

    let duration = start.elapsed();
    println!("Elapsed-{series}: {} [sec]", duration.as_secs_f64());

    dbg!(n_words);

    // With BENCH_TOKENS=<file>, write the tokens of every line after the timed
    // loop, one per line with an empty line after each input line, for
    // segmentation.py. The timed loop above is unchanged.
    if let Ok(path) = std::env::var("BENCH_TOKENS") {
        let mut out = std::io::BufWriter::new(std::fs::File::create(path).unwrap());
        for line in &lines {
            for token in jieba.cut(line, true) {
                writeln!(out, "{}", token.word).unwrap();
            }
            writeln!(out).unwrap();
        }
    }
}
