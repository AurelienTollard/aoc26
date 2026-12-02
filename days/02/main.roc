app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}

import pf.Monotonic
import pf.Stdout

import "input" as input1 : Str

parse_input = |file| {
	colors = Str.trim(file)
		|> Str.to_utf8
		|> List.map_try(Color.from_utf8) ?? crash "Failed to parse input"
	colors.prepend(Red)
}

Color := [Red, Orange, Yellow, Green, Blue, Violet].{
	from_utf8 : U8 -> Try(Color, _)
	from_utf8 = |c| {
		match c {
			'r' => Ok(Red)
			'o' => Ok(Orange)
			'y' => Ok(Yellow)
			'g' => Ok(Green)
			'b' => Ok(Blue)
			'v' => Ok(Violet)
			_ => Err(InvalidColor(c))
		}
	}

	index : Color -> U64
	index = |c| match c {
		Red => 0
		Orange => 1
		Yellow => 2
		Green => 3
		Blue => 4
		Violet => 5
	}

	is_eq : _
	to_hash : _
}

all_colors = [Red, Orange, Yellow, Green, Blue, Violet]

distance : Color, Color -> U64
distance = |from, to|
	((to.index() + 5 - from.index()) % 6) + 1

run : List(Color) -> U64
run = |program| {
	List.map2(program, List.drop_first(program, 1), |c1, c2| (c1, c2))
		|> List.fold(
			0,
			|acc, (c1, c2)| {
				acc + distance(c1, c2)
			},
		)
}

build_preference_table : () -> Dict(Color, List(Color))
build_preference_table = || {
	all_colors.fold(
		Dict.empty(),
		|dict, c1| {
			dict.insert(
				c1,
				all_colors.map(|c2| (c2, distance(c1, c2)))
					|> List.sort_by(|(_, d)| 6 - d)
					|> List.map(|(c2, _)| c2),
			)
		},
	)
}

preference_table = build_preference_table()

count_colors : List(Color) -> Dict(Color, U64)
count_colors = |program| {
	program.fold(
		Dict.empty(),
		|counts, c| counts.insert(c, (counts.get(c) ?? 0) + 1),
	)
}

pick_next : Dict(Color, U64), Color -> Try(Color, [NoneLeft])
pick_next = |counts, current| {
	preferences = preference_table.get(current) ?? crash "Unknown color"
	preferences.fold(
		Err(NoneLeft),
		|found, p| {
			match found {
				Ok(_) => found
				Err(_) =>
					if (counts.get(p) ?? 0) > 0 {
						Ok(p)
					} else {
						found
					}
			}
		},
	)
}

run2 : List(Color) -> U64
run2 = |program| {
	instructions = program.drop_first(1)
	var $counts = count_colors(instructions)
	var $current = Red
	var $total = 0
	for _ in instructions {
		next = pick_next($counts, $current) ?? crash "Ran out of instructions"
		$total = $total + distance($current, next)
		$counts = $counts.insert(next, ($counts.get(next) ?? 0) - 1)
		$current = next
	}
	$total
}

expect run(parse_input("obbvb")) == 16
expect run2(parse_input("rybryb")) == 32

main! = |_args| {
	start = Monotonic.now!()
	colors = parse_input(input1)

	answer1 = run(colors)
	answer2 = run2(colors)

	elapsed = Monotonic.elapsed!(start)
	Stdout.line!("Ans1: ${answer1.to_str()}")?
	Stdout.line!("Ans2: ${answer2.to_str()}")?
	Stdout.line!("In: ${elapsed.to_str()}")?
	Ok({})
}
