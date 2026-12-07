app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}

import pf.Monotonic
import pf.Stdout

import "input" as input1 : Str

SequenceId : Str

Position := { x : I64, y : I64 }.{
	translate : Position, Position -> Position
	translate = |from, to| {
		{ x: from.x + to.x, y: from.y + to.y }
	}

	between : Position, Position -> Position
	between = |a, b| {
		{ x: (a.x + b.x) // 2, y: (a.y + b.y) // 2 }
	}

	is_eq : _
}

parse_position : Str -> Try(Position, _)
parse_position = |token| {
	{ before: first, after: last } = token.split_first(",")?
	Ok({ x: I64.from_str(first)?, y: I64.from_str(last)? })
}

Instruction : [
	Absolute(Position),
	Relative({ diff : Position, from : SequenceId }),
	Between({ a : SequenceId, b : SequenceId }),
]

parse_instruction : Str -> Try((Str, Instruction), _)
parse_instruction = |token| {
	match token.split_on(" ") {
		[char, "is", "at", position] => Ok((char, Absolute(parse_position(position)?)))
		[char, "is", position, "from", target] => Ok((char, Relative({ diff: parse_position(position)?, from: target })))
		[char, "is", "between", a, "and", b] => Ok((char, Between({ a: a, b: b })))
		_ => Err(UnkownToken)
	}
}

parse_input : Str -> Dict(SequenceId, Instruction)
parse_input = |file| {
	Str.trim(file)
		|> Str.split_on("\n")
		|> List.fold(
			Dict.empty(),
			|d, i| {
				(seq, instr) = parse_instruction(i) ?? crash "Failed to parse token"
				d.insert(seq, instr)
			},
		)
}

solve : Dict(SequenceId, Instruction), SequenceId -> Position
solve = |instructions, start| {
	inner : Instruction -> Position
	inner = |inst| {
		match inst {
			Absolute(p) => p
			Relative({ diff: p, from: f }) => inner(instructions.get(f) ?? crash "Unknown Id").translate(p)
			Between({ a: a, b: b }) => inner(instructions.get(a) ?? crash "Unknown Id").between(inner(instructions.get(b) ?? crash "Unknown Id"))
		}
	}
	inner(instructions.get(start) ?? crash "UNknown start position")
}

ex1 =
	\\A is at 10606,13707
	\\B is +17,-161 from A
	\\C is -91,+60 from D
	\\E is at 10379,13888
	\\G is +0,-0 from H
	\\SHOVEL is between F and C
	\\F is at 9960,13817
	\\D is between E and B

expect parse_input(ex1) |> solve("SHOVEL") == { x: 10185, y: 13797 }

main! = |_args| {
	start = Monotonic.now!()
	input = parse_input(input1)

	answer1 = input |> solve("SHOVEL")
	# answer2 = input |> solve("X")

	elapsed = Monotonic.elapsed!(start)
	Stdout.line!("Ans1: ${answer1.x.to_str()},${answer1.y.to_str()}")?
	# Stdout.line!("Ans1: ${answer2.x.to_str()},${answer2.y.to_str()}")?
	Stdout.line!("In: ${elapsed.to_str()}")?
	Ok({})
}
