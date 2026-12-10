# Segments each line of stdin with lindera's Ruby binding and prints the time
# of the segmentation loop.
#
#     ruby bench.rb <dictionary>
#
# <dictionary> is the path of a built dictionary, such as the directory of
# lindera's ipadic release archive. Like the Rust benches, which call
# Segmenter::segment, it reads the surfaces of the tokens and not their
# details: Lindera::Tokenizer#tokenize_surfaces.

require 'lindera'

abort 'usage: bench.rb <dictionary>' unless ARGV.size == 1
tokenizer = Lindera::Tokenizer.new(Lindera.load_dictionary(ARGV[0]))

$stdin.set_encoding(Encoding::UTF_8)
lines = $stdin.each_line.map { |line| line.chomp("\n") }

n_words = 0
start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
lines.each do |line|
  n_words += tokenizer.tokenize_surfaces(line).size
end
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
puts format('Elapsed-lindera-ruby: %.9f [sec]', elapsed)
puts n_words

# With BENCH_TOKENS=<file>, write the tokens of every line after the timed
# loop, one per line with an empty line after each input line, for
# segmentation.py. The timed loop above is unchanged.
path = ENV.fetch('BENCH_TOKENS', '')
unless path.empty?
  File.open(path, 'w:UTF-8') do |out|
    lines.each do |line|
      tokenizer.tokenize_surfaces(line).each { |surface| out.write(surface, "\n") }
      out.write("\n")
    end
  end
end
