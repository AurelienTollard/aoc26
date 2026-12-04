app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}

import pf.Monotonic
import pf.Stdout

import "input" as input1 : Str

colors : Dict(U8, U8)
colors = Dict.from_list([('r', 0b1), ('o', 0b10), ('y', 0b100), ('g', 0b1000), ('b', 0b10000), ('v', 0b100000), ('?', 0xFF)])

parse_input = |file| {
	Str.trim(file)
		|> Str.split_on("\n")
		|> List.map(Str.to_utf8)
		|> List.map(|line| line.map(|c| colors.get(c) ?? crash "Failed parsing"))
}

same : List(U8), U64, U64, U64 -> Bool
same = |line, i, j, len| {
	for k in 0..<len {
		x = line.get(i + k) ?? 0
		y = line.get(j + k) ?? 0
		if x.bitwise_and(y) == 0 {
			return False
		}
	}
	True
}

fits : List(U8), U64 -> Bool
fits = |line, p| {
	columns : List(U8)
	columns = line.fold_with_index(
		List.repeat(0xFF, p),
		|cols, v, i| cols.set(i % p, (cols.get(i % p) ?? 0).bitwise_and(v)) ?? cols,
	)
	columns.all(|c| c != 0)
}

solve_line : List(U8) -> U64
solve_line = |line| {
	for p in 1..<line.len() {
		if fits(line, p) {
			return p
		}
	}
	line.len()
}

expect parse_input(ex1).fold(0, |acc, line| acc + solve_line(line)) == 16
expect parse_input(ex2).join() |> solve_line == 16

main! = |_args| {
	start = Monotonic.now!()
	input = parse_input(input1)

	answer1 = input.fold(0, |acc, line| acc + solve_line(line))
	answer2 = input.join() |> solve_line

	elapsed = Monotonic.elapsed!(start)
	Stdout.line!("Ans1: ${answer1.to_str()}")?
	Stdout.line!("Ans2: ${answer2.to_str()}")?
	Stdout.line!("In: ${elapsed.to_str()}")?
	Ok({})
}
