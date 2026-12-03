app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}

import pf.Monotonic
import pf.Stdout

import "input" as input1 : Str

Point : (I64, I64)

Map := { filled : Set(Point), rows : List(List(Point)), dim : (U64, U64) }

parse_input : Str -> Map
parse_input = |file| {
	lines = Str.trim(file)
		|> Str.split_on("\n")
		|> List.map(Str.to_utf8)

	rows = lines.map_with_index(
		|line, y|
			line.fold_with_index(
				[],
				|pts, c, x| match c {
					'#' => pts.append((x.to_i64_wrap(), y.to_i64_wrap()))
					_ => pts
				},
			),
	)

	Map.{
		filled: Set.from_list(rows.join()),
		rows: rows,
		dim: ((lines.first() ?? []).len(), lines.len()),
	}
}

right_of : Map, Point -> List(Point)
right_of = |map, (px, py)| (map.rows.get(py.to_u64_wrap()) ?? []).keep_if(|(x, _)| x > px)

quadrant : Map, Point -> List(Point)
quadrant = |map, (px, py)| map.rows.drop_first(py.to_u64_wrap()).join().keep_if(|(x, _)| x > px)

has_square : Map, Point, Point -> Bool
has_square = |map, (px, py), (qx, qy)| {
	(dx, dy) = (qx - px, qy - py)
	map.filled.contains((px - dy, py + dx)) and map.filled.contains((qx - dy, qy + dx))
}

count_squares : Map, (Map, Point -> List(Point)) -> U64
count_squares = |map, candidates|
	map.filled.fold(0, |acc, p| acc + candidates(map, p).count_if(|q| has_square(map, p, q)))

check_rect : Map -> U64
check_rect = |map| count_squares(map, right_of)

check_rotated : Map -> U64
check_rotated = |map| count_squares(map, quadrant)

main! = |_args| {
	start = Monotonic.now!()
	map = parse_input(input1)

	answer1 = check_rect(map)
	answer2 = check_rotated(map)

	elapsed = Monotonic.elapsed!(start)
	Stdout.line!("Ans1: ${answer1.to_str()}")?
	Stdout.line!("Ans2: ${answer2.to_str()}")?
	Stdout.line!("In: ${elapsed.to_str()}")?
	Ok({})
}
