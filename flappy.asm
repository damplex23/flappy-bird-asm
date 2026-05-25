global _start
%macro sys 1-4
mov rax, %1
%if %0>1
mov rdi, %2
%endif
%if %0>2
mov rsi, %3
%endif
%if %0>3
mov rdx, %4
%endif
syscall
%endmacro
section .data
bird_vy dq 0
gravity dq 12
jump_v dq -160
pipe_speed dq 128 ; 0.5 chars per frame
pipe_gap_size dq 10
score dq 0
init_seq db 27, "[?1049h", 27, "[?25l" ; alt buffer, hide cursor
init_seq_len equ $ - init_seq
frame_seq db 27, "[2J" ; clear screen only
frame_seq_len equ $ - frame_seq
restore_seq db 27, "[?1049l", 27, "[?25h" ; exit alt buffer, show cursor
restore_seq_len equ $ - restore_seq
bird_char db 27, "[33m", 0xe2, 0x96, 0x88, 0xe2, 0x96, 0x88, 0xe2, 0x96, 0x88, 27, "[0m"
bird_char_len equ $ - bird_char
pipe_char db 27, "[32m", 0xe2, 0x96, 0x88, 0xe2, 0x96, 0x88, 0xe2, 0x96, 0x88, 0xe2, 0x96, 0x88, 27, "[0m"
pipe_char_len equ $ - pipe_char
game_over_msg db "GAME OVER", 10
game_over_len equ $ - game_over_msg
ts:
dq 0            ; sec
dq 33333333     ; 33.3ms
section .bss
termios_orig resb 60
termios_raw resb 60
winsize resb 8
max_x resq 1
max_y resq 1
bird_y_fp resq 1
pipe_x_fp resq 4
pipe_gap_y resq 4
input_buf resb 1
out_buf resb 8192
out_len resq 1
section .text
_start:
sys 16, 0, 0x5401, termios_orig
mov rsi, termios_orig
mov rdi, termios_raw
mov rcx, 60
rep movsb
mov eax, dword [termios_raw + 12] ; c_lflag
and eax, ~(2 | 8)
mov dword [termios_raw + 12], eax
mov byte [termios_raw + 17 + 6], 0 ; VMIN = 0
mov byte [termios_raw + 17 + 5], 0 ; VTIME = 0
sys 16, 0, 0x5402, termios_raw
sys 16, 1 ; stdout, 0x5413, winsize
movzx eax, word [winsize+2] ; ws_col
cmp rax, 20
jge .x_ok
mov rax, 80
.x_ok:
mov [max_x], rax
movzx eax, word [winsize] ; ws_row
cmp rax, 24
jge .y_ok
mov rax, 24
.y_ok:
mov [max_y], rax
shr rax, 1
shl rax, 8
mov [bird_y_fp], rax
mov rcx, 0
.init_pipes:
mov rax, rcx
imul rax, 40
add rax, [max_x]
shl rax, 8
mov [pipe_x_fp + rcx*8], rax
mov rax, rcx
imul rax, 7
mov rdx, [max_y]
sub rdx, 19
push rcx
mov rcx, rdx
xor rdx, rdx
div rcx
add rdx, 5
pop rcx
mov [pipe_gap_y + rcx*8], rdx
inc rcx
cmp rcx, 4
jl .init_pipes
sys 1, 1, init_seq, init_seq_len
.main_loop:
call handle_input
call update_physics
call check_collision
cmp rax, 1
je .game_over
call draw_screen
mov rax, 35
mov rdi, ts
xor rsi, rsi
syscall
jmp .main_loop
.game_over:
sys 16, 0, 0x5402, termios_orig
sys 1, 1, restore_seq, restore_seq_len
sys 1, 1, game_over_msg, game_over_len
sys 60, [score] ; exit code = score
handle_input:
sys 0, 0, input_buf, 1
cmp rax, 1
jne .no_input
cmp byte [input_buf], ' '
jne .no_input
mov rax, [jump_v]
mov [bird_vy], rax
.no_input:
.flush:
sys 0, 0, input_buf, 1
cmp rax, 1
je .flush
ret
update_physics:
mov rax, [bird_vy]
add rax, [gravity]
mov [bird_vy], rax
mov rcx, [bird_y_fp]
add rcx, rax
cmp rcx, 256
jge .no_ceil
mov rcx, 256
mov qword [bird_vy], 0
.no_ceil:
mov r9, [max_y]
shl r9, 8
cmp rcx, r9
jle .no_floor
mov rcx, r9
.no_floor:
mov [bird_y_fp], rcx
mov rcx, 0
.update_pipes:
mov rax, [pipe_x_fp + rcx*8]
sub rax, [pipe_speed]
mov rdx, rax
shr rdx, 8
cmp rdx, 1
jg .pipe_ok
mov r8, 4 * 40
shl r8, 8
add rax, r8
push rcx
mov rcx, [score]
inc rcx
mov [score], rcx
mov rdx, [score]
imul rdx, 7
mov rcx, [max_y]
sub rcx, 19
push rax
mov rax, rdx
xor rdx, rdx
div rcx
add rdx, 5
pop rax
pop rcx
mov [pipe_gap_y + rcx*8], rdx
.pipe_ok:
mov [pipe_x_fp + rcx*8], rax
inc rcx
cmp rcx, 4
jl .update_pipes
ret
check_collision:
xor rax, rax
mov rcx, [bird_y_fp]
shr rcx, 8
mov r9, [max_y]
dec r9
cmp rcx, r9
jge .collide
mov rcx, 0
.col_loop:
mov rdx, [pipe_x_fp + rcx*8]
shr rdx, 8
cmp rdx, 12
jg .col_next
cmp rdx, 7
jl .col_next
mov r8, [bird_y_fp]
shr r8, 8
mov r9, [pipe_gap_y + rcx*8]
cmp r8, r9
jl .collide ; top hits upper
mov r10, r9
add r10, [pipe_gap_size]
mov r11, r8
inc r11 ; bottom
cmp r11, r10
jg .collide ; bottom hits lower
.col_next:
inc rcx
cmp rcx, 4
jl .col_loop
.no_collide:
ret
.collide:
mov rax, 1
ret
draw_screen:
mov qword [out_len], 0
mov rsi, frame_seq
mov rcx, frame_seq_len
call append_out
mov r11, 0
.draw_pipes:
mov rsi, [pipe_x_fp + r11*8]
shr rsi, 8
cmp rsi, [max_x]
jg .pipe_next
mov r12, 1
.pipe_y_loop:
mov rax, [pipe_gap_y + r11*8]
cmp r12, rax
jl .draw_pipe_block
mov rcx, rax
add rcx, [pipe_gap_size]
cmp r12, rcx
jg .draw_pipe_block
jmp .pipe_y_next
.draw_pipe_block:
mov rdi, r12
mov rsi, [pipe_x_fp + r11*8]
shr rsi, 8
call set_cursor_pos
mov rsi, pipe_char
mov rcx, pipe_char_len
call append_out
.pipe_y_next:
inc r12
cmp r12, [max_y]
jle .pipe_y_loop
.pipe_next:
inc r11
cmp r11, 4
jl .draw_pipes
mov rdi, [bird_y_fp]
shr rdi, 8
mov rsi, 10 ; bird x
call set_cursor_pos
mov rsi, bird_char
mov rcx, bird_char_len
call append_out
mov rdi, [bird_y_fp]
shr rdi, 8
inc rdi ; bird y + 1
mov rsi, 10 ; bird x
call set_cursor_pos
mov rsi, bird_char
mov rcx, bird_char_len
call append_out
sys 1, 1, out_buf, [out_len]
ret
append_out:
mov rdi, out_buf
add rdi, [out_len]
push rcx
rep movsb
pop rcx
add [out_len], rcx
ret
itoa:
mov rcx, 10
xor r8, r8
.itoa_loop:
xor rdx, rdx
div rcx
add dl, '0'
push rdx
inc r8
test rax, rax
jnz .itoa_loop
.itoa_pop:
pop rax
mov rdi, out_buf
add rdi, [out_len]
mov [rdi], al
inc qword [out_len]
dec r8
jnz .itoa_pop
ret
set_cursor_pos:
push rsi
push rdi
mov rdi, out_buf
add rdi, [out_len]
mov byte [rdi], 27
mov byte [rdi+1], '['
add qword [out_len], 2
pop rax ; Y
call itoa
mov rdi, out_buf
add rdi, [out_len]
mov byte [rdi], ';'
inc qword [out_len]
pop rax ; X
call itoa
mov rdi, out_buf
add rdi, [out_len]
mov byte [rdi], 'H'
inc qword [out_len]
ret
