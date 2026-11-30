use crate::{DayEntry, days, example_input, example_path, get_day, real_input};
use clap::Parser;
use std::process::ExitCode;
use std::time::Instant;

#[derive(Parser)]
#[command(about = "Run Advent of Code solutions (example first, then real input)")]
struct Cli {
    #[arg(value_parser = clap::value_parser!(u8).range(1..=25))]
    day: Option<u8>,
}

pub fn run() -> ExitCode {
    let cli = Cli::parse();

    let selected = match cli.day {
        None => days(),
        Some(n) => match get_day(n) {
            Some(d) => vec![d],
            None => {
                eprintln!("day {n} is not registered");
                return ExitCode::FAILURE;
            }
        },
    };

    let mut ok = true;
    for d in selected {
        println!("Day {:02} ({})", d.day, d.name);
        for part in [1, 2] {
            ok &= run_part(d, part, true);
            ok &= run_part(d, part, false);
        }
    }
    if ok {
        ExitCode::SUCCESS
    } else {
        ExitCode::FAILURE
    }
}

fn run_part(d: &DayEntry, part: u8, example: bool) -> bool {
    let label = format!("part {part}{}:", if example { " example" } else { "" });
    let expected = d.expected[part as usize - 1].filter(|_| example);

    // A missing example file is fine unless an expected answer was declared.
    if example && expected.is_none() && !example_path(d.day, part).exists() {
        return true;
    }

    let input = if example {
        example_input(d.day, part)
    } else {
        real_input(d.day)
    };
    let input = match input {
        Ok(i) => i,
        Err(e) => {
            println!("  {label:<16} {e}");
            return false;
        }
    };
    let f = if part == 1 { d.part1 } else { d.part2 };
    let t = Instant::now();
    let answer = f(input);
    let elapsed = t.elapsed();

    let (check, ok) = match expected {
        Some(exp) if exp == answer => ("  ✓".to_string(), true),
        Some(exp) => (format!("  ✗ expected {exp}"), false),
        None => (String::new(), true),
    };
    println!("  {label:<16} {answer:<20} ({elapsed:.2?}){check}");
    ok
}
