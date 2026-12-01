app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}

import pf.Monotonic
import pf.Stdout

import "example1" as example1 : Str
import "input1" as input1 : Str

parse_input = |file| {
	Str.trim(file)
		|> Str.split_on("\n")
		|> List.map_try(U64.from_str)
}

top_n_product : Dict(U64, U64), U64 -> (U64, U64)
top_n_product = |counts, n| {
	sorted = counts.to_list()
		|> List.sort_by_reversed(|(_, count)| count)

	(
		sorted
			|> List.take_first(n)
			|> List.fold(1, |acc, (val, _)| acc * val),
		sorted
			|> List.take_last(n)
			|> List.fold(1, |acc, (val, _)| acc * val),
	)
}

main! = |_args| {
	input = parse_input(input1)?
	start = Monotonic.now!()

	var $inventory = Dict.empty()
	for i in input {
		count = $inventory.get(i) ?? 0
		$inventory = $inventory.insert(i, count + 1)
	}
	(answer1, answer2) = top_n_product($inventory, 3)

	elapsed = Monotonic.elapsed!(start)
	Stdout.line!("Ans1: ${answer1.to_str()}, Ans2: ${answer2.to_str()}")?
	Stdout.line!("In: ${elapsed.to_str()}")?
	Ok({})
}
