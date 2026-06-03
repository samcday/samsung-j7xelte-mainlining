/* SPDX-License-Identifier: GPL-2.0 */

	.section .text
	.global _start

_start:
	mov	x0, #1
	adr	x1, message
	mov	x2, #message_len
	mov	x8, #64			// write(1, message, message_len)
	svc	#0

	movz	x3, #0x0400, lsl #16
1:
	subs	x3, x3, #1
	b.ne	1b

	mov	x4, xzr
	str	xzr, [x4]			// PID 1 fault: kernel should panic.

2:
	wfe
	b	2b

message:
	.ascii	"\n[j7xelte-initramfs] PID1 reached; intentionally crashing for panic=1/ramoops test\n"
	.equ	message_len, . - message
