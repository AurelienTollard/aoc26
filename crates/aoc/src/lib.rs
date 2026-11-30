use std::fmt::Display;
use std::fs::File;
use std::io::{self, BufReader};
use std::path::PathBuf;

pub use aoc_macros::day;
pub use inventory;

mod runner;
pub use runner::run;

pub type Input = BufReader<File>;

pub trait Solution {
    fn part1(_input: Input) -> impl Display {
        "not implemented"
    }
    fn part2(_input: Input) -> impl Display {
        "not implemented"
    }
}

pub struct DayEntry {
    pub day: u8,
    pub name: &'static str,
    pub part1: fn(Input) -> String,
    pub part2: fn(Input) -> String,
    pub expected: [Option<&'static str>; 2],
}

inventory::collect!(DayEntry);

pub fn days() -> Vec<&'static DayEntry> {
    let mut v: Vec<_> = inventory::iter::<DayEntry>.into_iter().collect();
    v.sort_by_key(|d| d.day);
    v
}

pub fn get_day(day: u8) -> Option<&'static DayEntry> {
    inventory::iter::<DayEntry>
        .into_iter()
        .find(|d| d.day == day)
}

pub fn inputs_dir() -> PathBuf {
    std::path::Path::new(env!("CARGO_MANIFEST_DIR"))
        .ancestors()
        .nth(2)
        .expect("workspace root")
        .join("inputs")
}

pub fn input_path(day: u8) -> PathBuf {
    inputs_dir().join(format!("day{day:02}.txt"))
}

pub fn example_path(day: u8, part: u8) -> PathBuf {
    if part == 2 {
        let p = inputs_dir().join(format!("day{day:02}.example2.txt"));
        if p.exists() {
            return p;
        }
    }
    inputs_dir().join(format!("day{day:02}.example.txt"))
}

fn open(path: PathBuf) -> io::Result<Input> {
    File::open(&path)
        .map(BufReader::new)
        .map_err(|e| io::Error::new(e.kind(), format!("{}: {e}", path.display())))
}

pub fn real_input(day: u8) -> io::Result<Input> {
    open(input_path(day))
}

pub fn example_input(day: u8, part: u8) -> io::Result<Input> {
    open(example_path(day, part))
}
