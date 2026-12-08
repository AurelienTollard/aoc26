app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}

import pf.Monotonic
import pf.Stdout

import "input" as input1 : Str

Input : { seed : Str, start : U64, length : U64 }

parse_input : Str -> Input
parse_input = |file| {
	match Str.trim(file).split_on("\n") {
		[seed, start, length] => {
			seed: seed.drop_prefix("Seed: "),
			start: U64.from_str(start.drop_prefix("Password start: ")) ?? crash "Invalid password start",
			length: U64.from_str(length.drop_prefix("Password length: ")) ?? crash "Invalid password length",
		}
		_ => crash "Expected 3 lines: seed, password start, password length"
	}
}

ex1 =
	\\Seed: abcde
	\\Password start: 60
	\\Password length: 8

triangular : U64 -> U64
triangular = |input| {
	input * (input + 1) // 2
}

num_step : Input -> U64
num_step = |input| {
	var $len = input.seed.to_utf8().len()
	var $steps = 0.U64
	while $len < input.start {
		$steps = $steps + 1
		$len = $len + $steps
	}
	$steps
}

char_at : Input, U64 -> U8
char_at = |input, pos| {
	seed = input.seed.to_utf8()
	seed_len = seed.len()
	var $p = pos
	while $p > seed_len {
		k = num_step({ ..input, start: $p })
		offset = $p - (seed_len + triangular(k - 1) + 1)
		$p = 2 * k - 1 - offset
	}
	seed.get($p - 1) ?? crash "Position ${$p.to_str()} outside the seed"
}

password : Input -> Try(Str, _)
password = |input| {
	var $letters = []
	for i in (0.U64).to(input.length - 1) {
		$letters = $letters.append(char_at(input, input.start + i))
	}
	Str.from_utf8($letters)
}

main! = |_args| {
	start = Monotonic.now!()
	input = parse_input(input1)

	answer1 = password(input)?
	answer2 = password({ ..input, start: input.start + 100000000000000.U64 })?

	elapsed = Monotonic.elapsed!(start)
	Stdout.line!("Ans1: ${answer1}")?
	Stdout.line!("Ans2: ${answer2}")?
	Stdout.line!("In: ${elapsed.to_str()}")?
	Ok({})
}
