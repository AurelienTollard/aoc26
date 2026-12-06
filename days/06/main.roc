app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}

import pf.Monotonic
import pf.Stdout

import "input" as input1 : Str

Graph := { edges : Dict(U64, Set(U64)) }.{
	empty : () -> Graph
	empty = || Graph.{ edges: Dict.empty() }

	insert : Graph, U64, U64 -> Graph
	insert = |graph, a, b| {
		link = |edges, from, to| edges.insert(from, (edges.get(from) ?? Set.empty()).insert(to))
		Graph.{ edges: link(link(graph.edges, a, b), b, a) }
	}

	get : Graph, U64 -> Set(U64)
	get = |graph, node| graph.edges.get(node) ?? Set.empty()
}

Point := { x : U64, y : U64 }.{
	is_eq : _
}

num : Str -> U64
num = |s| U64.from_str(s) ?? crash "Not a number: ${s}"

parse_input : Str -> List((U64, List(U64)))
parse_input = |file| {
	Str.trim(file)
		|> Str.split_on("\n")
		|> List.map(
			|line| {
				{ before, after } = line.split_first("-") ?? crash "No - in: ${line}"
				(num(before), after.split_on(",").map(num))
			},
		)
}

build_graph : List((U64, List(U64))) -> Graph
build_graph = |input| {
	input.fold(
		Graph.empty(),
		|g, (n, conns)| {
			conns.fold(g, |g2, conn| g2.insert(n, conn))
		},
	)
}

get_corners : Graph -> List(U64)
get_corners = |g| {
	g.edges.fold(
		List.with_capacity(4),
		|acc, id, n| {
			if n.len() == 2 {
				acc.append(id)
			} else {
				acc
			}
		},
	)
}

distance : Graph, U64 -> Dict(U64, U64)
distance = |g, start| {
	inner : Set(U64), U64, Dict(U64, U64) -> Dict(U64, U64)
	inner = |frontier, depth, dists| {
		if frontier.is_empty() {
			dists
		} else {
			next = frontier
				.fold(Set.empty(), |acc, id| acc.union(g.get(id)))
				.keep_if(|i| !dists.contains(i))
			inner(next, depth + 1, next.fold(dists, |d, i| d.insert(i, depth + 1)))
		}
	}
	inner(Set.from_list([start]), 0, Dict.from_list([(start, 0)]))
}

max_distance : Dict(U64, U64) -> U64
max_distance = |distances| {
	distances.fold(
		(0, 0),
		|(max_id, max_d), id, d| if d > max_d {
			(id, d)
		} else {
			(max_id, max_d)
		},
	).0
}

middle : Graph -> U64
middle = |g| {
	corner_dists = get_corners(g).map(|c| distance(g, c))
	farthest_corner = |id| corner_dists.map(|d| d.get(id) ?? 0).max() ?? 0
	g.edges.keys().sort_by(farthest_corner).first() ?? crash "Empty graph"
}

local_positions : Graph -> Dict(U64, (I64, I64))
local_positions = |g| {
	corners = get_corners(g)
	c0 = corners.first() ?? crash "No corner"
	d0 = distance(g, c0)
	n = d0.fold(
		0,
		|m, _, d| if d > m {
			d
		} else {
			m
		},
	) // 2
	c1 = corners.find_first(|c| d0.get(c) == Ok(n)) ?? crash "No adjacent corner"
	d1 = distance(g, c1)
	d0.fold(
		Dict.empty(),
		|acc, id, a| {
			(da, db, dn) = (a.to_i64_wrap(), (d1.get(id) ?? 0).to_i64_wrap(), n.to_i64_wrap())
			acc.insert(id, ((da - db + dn) // 2, (da + db - dn) // 2))
		},
	)
}

orient : (I64, I64), { swap : Bool, sx : I64, sy : I64 } -> (I64, I64)
orient = |(x, y), { swap, sx, sy }| {
	(a, b) = if swap {
		(y, x)
	} else {
		(x, y)
	}
	(sx * a, sy * b)
}

triangulate : Graph, U64, List((U64, Point)) -> Point
triangulate = |g, target, points| {
	local = local_positions(g)
	at = |id| local.get(id) ?? crash "Unknown light ${id.to_str()}"
	refs = points.map(|(id, p)| (at(id), (p.x.to_i64_wrap(), p.y.to_i64_wrap())))
	(first_local, (wx, wy)) = refs.first() ?? crash "No reference light"
	orientations = [False, True]
		.map(|swap| [(1, 1), (1, -1), (-1, 1), (-1, -1)].map(|(sx, sy)| { swap, sx, sy }))
		.join()

	for o in orientations {
		(fx, fy) = orient(first_local, o)
		place = |local_pos| {
			(x, y) = orient(local_pos, o)
			(x + wx - fx, y + wy - fy)
		}
		if refs.all(|(local_pos, world)| place(local_pos) == world) {
			(x, y) = place(at(target))
			return { x: x.to_u64_wrap(), y: y.to_u64_wrap() }
		}
	}
	crash "No orientation puts every reference light on its coordinates"
}

ex1 =
	\\7-8
	\\6-9,8
	\\1-4,6
	\\5-7,6,2
	\\9-2,4
	\\3-1
	\\8-3

expect parse_input(ex1)
	|> build_graph
	|> middle
	== 6

expect parse_input(ex1)
	|> build_graph
	|> triangulate(7, [(1, { x: 11, y: 20 }), (2, { x: 10, y: 22 }), (3, { x: 12, y: 20 })])
	== { x: 12, y: 22 }

main! = |_args| {
	start = Monotonic.now!()
	input = parse_input(input1) |> build_graph

	answer1 = input |> middle
	answer2 = input |> triangulate(2026, [(1, { x: 47, y: 30 }), (2, { x: 29, y: 59 }), (3, { x: 56, y: 35 })])

	elapsed = Monotonic.elapsed!(start)
	Stdout.line!("Ans1: ${answer1.to_str()}")?
	Stdout.line!("Ans2: ${answer2.x.to_str()},${answer2.y.to_str()}")?
	Stdout.line!("In: ${elapsed.to_str()}")?
	Ok({})
}
