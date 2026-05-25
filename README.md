# Flappy Bird in Pure x86-64 Assembly (PS: I Hate my free time) 

A fully functional, terminal-based Flappy Bird clone written entirely in **x86-64 NASM Assembly (PS: I hate myself)** for Linux. 

This project uses **zero C dependencies (no libc)**. It interacts directly with the Linux kernel via syscalls because im a masochist.

## Features

- **100% Pure Assembly**: No external libraries, no `printf`, no C runtime. (like all those sissy libs users out there)
- **Direct Syscalls**: Uses `sys_read`, `sys_write`, `sys_ioctl`, and `sys_nanosleep` directly.(like all those maga shit stains who call their wife's boyfriend 2-4 times a day)
- **Dynamic Terminal Size**: Uses `TIOCGWINSZ` to fetch your terminal's exact dimensions and scales the game boundaries dynamically. (like all those soy boys)
- **Raw Mode Input**: Manually modifies the `termios` struct via `TCGETS`/`TCSETS` to enable non-blocking, unbuffered keyboard input. (like gigachads do)
- **Fixed-Point Physics**: Uses sub-pixel physics rendering for smooth, snappy gravity and jump arcs. (ps: i like floaty numbers but i cant use them here, fuckers)
- **2D Graphics**: Renders multi-block sprites using the UTF-8 block character (`█`) and ANSI escape color codes like in the old days, i like how it looks on my wifes boyfriend 39" ultrawide
- **Multiple Pipes**: Tracks and renders an array of concurrent pipes with randomized gaps. (except if you're gay) 

## How to Build & Run

### Prerequisites
You need `nasm` installed on your Linux machine.
```bash
sudo apt install nasm # or you know use the package manager (like if you use arch use pacman you dumbass)
```

### Compile 
Use `nasm` to assemble the object file, then use `ld` to link it into a native executable:
```bash
nasm -f elf64 flappy.asm
ld -o flappy flappy.o
```

### Run (PS: I LOVE LINUX)
```bash
./flappy
```

## Controls 
- **Spacebar**: Flap/Jump
- **Collision**: The game will automatically exit and restore your terminal state if you hit the ground or a pipe.

## Technical Details (for nerds) (ps: fuck compilers) 
* **Rendering**: The screen is drawn using ANSI escape sequences. A double-buffer approach is simulated by building a single large output string in memory per frame, then invoking `sys_write` once to prevent flickering. Integer-to-ASCII conversion (`itoa`) is implemented manually to support cursor positioning `\x1b[Y;XH` for huge terminals. (PS: I LIKE BIG TERMINALS)
* **Timing**: A 30 FPS frame rate is enforced using `sys_nanosleep`. (PS: I LIKE TO LIVE DANGEROUSLY)
