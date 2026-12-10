use std::{
    arch::asm,
    io::{Read, Write},
    time::Duration,
};

fn main() {
    turn_off_canonical_mode();

    let stdin = std::io::stdin();

    print!("\x1b[?996n");
    std::io::stdout().flush().unwrap();
    std::thread::sleep(Duration::from_millis(30));

    let mut out = Vec::<u8>::with_capacity(20);
    let mut buf = [0_u8; 10];
    let mut stdin = stdin.lock();
    while let Ok(bytes_read) = stdin.read(&mut buf) {
        if bytes_read == 0 {
            break;
        }

        out.extend_from_slice(&buf[0..bytes_read]);
    }

    if out.len() < 9 {
        std::process::exit(1);
    }

    let resp = out[7] - b'0';
    println!("{resp}");
}

/// Kernel termios definition for Linux x86_64
#[repr(C)]
#[derive(Clone, Copy, Default)]
struct Termios {
    c_iflag: u32,
    c_oflag: u32,
    c_cflag: u32,
    c_lflag: u32,
    c_line: u8,
    c_cc: [u8; 32],
}

// ioctl request numbers
const TCGETS: u64 = 0x5401;
const TCSETS: u64 = 0x5402;

// Flag masks in c_lflag
const ECHO: u32 = 0o000010; // 0x08
const ICANON: u32 = 0o000002; // 0x02

// c_cc control character indices
const VTIME: usize = 5;
const VMIN: usize = 6;

fn syscall_ioctl(fd: u64, cmd: u64, arg: *mut Termios) -> i64 {
    let ret: i64;
    unsafe {
        asm!(
            "syscall",
            in("rax") 16, // SYS_ioctl
            in("rdi") fd,
            in("rsi") cmd,
            in("rdx") arg,
            lateout("rcx") _,
            lateout("r11") _,
            lateout("rax") ret,
            options(nostack)
        );
    }
    ret
}

fn turn_off_canonical_mode() {
    let mut original_termios = Termios::default();
    // 1. Get current terminal settings for STDIN (fd 0)
    if syscall_ioctl(0, TCGETS, &mut original_termios) < 0 {
        eprintln!("Failed to get terminal attributes (stdin might not be a TTY)");
        return;
    }

    // 2. Prepare raw mode settings
    let mut raw = original_termios;
    raw.c_lflag &= !(ICANON | ECHO); // Disable line-buffering and echo
    raw.c_cc[VMIN] = 0; // Non-blocking read (return immediately if no byte ready)
    raw.c_cc[VTIME] = 2; // Read timeout in 0.1s units (2 = 200 ms)

    // 3. Apply raw mode
    syscall_ioctl(0, TCSETS, &mut raw);
}
