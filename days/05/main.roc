app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}

import pf.Monotonic
import pf.Stdout

import "input" as input1 : Str

Button : [Digit(U64), Times(U64), Divide(U64), Replace(U64, U64), Oct, Backspace]

num : Str -> U64
num = |s| U64.from_str(s) ?? crash "Not a number: ${s}"

parse_button : Str -> Button
parse_button = |token| {
	inner = token.drop_prefix("[").drop_suffix("]")
	match inner.split_first("->") {
		Ok({ before, after }) => Replace(num(before), num(after))
		_ if inner == "oct" => Oct
		_ if inner == "bksp" => Backspace
		_ if inner.starts_with("*") => Times(num(inner.drop_prefix("*")))
		_ if inner.starts_with("/") => Divide(num(inner.drop_prefix("/")))
		_ => Digit(num(inner))
	}
}

parse_input : Str -> List(Button)
parse_input = |file| {
	Str.trim(file)
		|> Str.split_on(" ")
		|> List.map(parse_button)
}

is_root : Button -> Bool
is_root = |button| {
	match button {
		Digit(_) => True
		Replace(0, _) => True
		_ => False
	}
}

replace_digit : U64, U64, U64 -> U64
replace_digit = |n, a, b| {
	last = if n % 10 == a {
		b
	} else {
		n % 10
	}
	if n < 10 {
		last
	} else {
		replace_digit(n // 10, a, b) * 10 + last
	}
}

to_oct : U64 -> U64
to_oct = |n| if n < 8 {
	n
} else {
	to_oct(n // 8) * 10 + n % 8
}

solve_button : U64, Button -> U64
solve_button = |screen, button| {
	match button {
		Digit(n) => screen * 10 + n
		Times(n) => screen * n
		Divide(n) => screen // n
		Replace(a, b) => replace_digit(screen, a, b)
		Oct => to_oct(screen)
		Backspace => screen // 10
	}
}

press : U64, Button -> U64
press = |screen, button| {
	n = solve_button(screen, button)
	if n > 9999 {
		screen
	} else {
		n
	}
}

first_level : List(Button) -> Set(U64)
first_level = |buttons| buttons.keep_if(is_root).map(|b| press(0, b)) |> Set.from_list

step : Set(U64), List(Button) -> Set(U64)
step = |screens, buttons|
	screens.fold(Set.empty(), |next, screen| buttons.fold(next, |acc, b| acc.insert(press(screen, b))))

level : List(Button), U64 -> Set(U64)
level = |buttons, n| {
	var $screens = first_level(buttons)
	for _ in 1..<n {
		$screens = step($screens, buttons)
	}
	$screens
}

settle : List(Button) -> Set(U64)
settle = |buttons| {
	go = |screens| {
		next = step(screens, buttons)
		if next == screens {
			screens
		} else {
			go(next)
		}
	}
	go(first_level(buttons))
}

sum : Set(U64) -> U64
sum = |set| set.fold(0, |acc, value| acc + value)

solve_n : List(Button), U64 -> U64
solve_n = |buttons, n| sum(level(buttons, n))

solve : List(Button) -> U64
solve = |buttons| solve_n(buttons, 3)

solve2 : List(Button) -> U64
solve2 = |buttons| sum(settle(buttons))

ex1 = "[9] [*9] [/2] [1->9] [oct] [bksp]"

expect solve(parse_input(ex1)) == 4268
expect solve2(parse_input(ex1)) == 35332647

main! = |_args| {
	start = Monotonic.now!()
	input = parse_input(input1)

	answer1 = solve(input)
	answer2 = solve2(input)

	elapsed = Monotonic.elapsed!(start)
	Stdout.line!("Ans1: ${answer1.to_str()}")?
	Stdout.line!("Ans2: ${answer2.to_str()}")?
	Stdout.line!("In: ${elapsed.to_str()}")?
	Ok({})
}
