use vm::Machine;

fn main() {
    let mut machine = Machine::new();
    let args: Vec<String> = std::env::args().skip(1).collect();
    if args.len() < 1 {
        eprintln!("Usage: vm input_file");
        std::process::exit(1);
    }
    let input = args[0].clone();
    let program = std::fs::read(input).unwrap();
    machine.load_program(&program);
    machine.load_args(&args);
    machine.run().unwrap();
    println!("{:?}", machine);
}
