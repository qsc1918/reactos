/*
 * COPYRIGHT:   See COPYING in the top level directory
 * PROJECT:     ReactOS system libraries
 * FILE:        dll/win32/kernel32/client/amd64/fiber.S
 * PURPOSE:     Fiber context switch code for the amd64 architecture
 */

#include <asm.inc>
#include <ksamd64.inc>

EXTERN BaseThreadStartup:PROC

.code64

/*
 * Entry point for a newly created fiber.
 * BaseInitializeContext stored the start routine in FiberContext.Rcx and
 * its parameter in FiberContext.Rdx.
 */
PUBLIC BaseFiberStartup
FUNC BaseFiberStartup
    .ENDPROLOG

    /* Get the current fiber from the TEB */
    mov rax, gs:[TEB_FIBER_DATA]

    /* Load the start routine and its parameter */
    mov rdx, [rax + FIBER_CONTEXT_RDX]
    mov rcx, [rax + FIBER_CONTEXT_RCX]

    /* The fiber stack is 16-byte aligned at this point. Skip a slot so that
       BaseThreadStartup is entered with the alignment of a called function
       (RSP % 16 == 8). */
    sub rsp, 8

    /* BaseThreadStartup calls the start routine and terminates the thread */
    jmp BaseThreadStartup
ENDFUNC

/*
 * VOID
 * WINAPI
 * SwitchToFiber(
 *     _In_ LPVOID lpFiber);  // rcx
 */
PUBLIC SwitchToFiber
FUNC SwitchToFiber
    .ENDPROLOG

    /* Get the TEB and the currently active fiber */
    mov rdx, gs:[TEB_SELF]
    mov r8, [rdx + TEB_FIBER_DATA]

    /* Save non-volatile integer registers */
    mov [r8 + FIBER_CONTEXT_RBX], rbx
    mov [r8 + FIBER_CONTEXT_RBP], rbp
    mov [r8 + FIBER_CONTEXT_RSI], rsi
    mov [r8 + FIBER_CONTEXT_RDI], rdi
    mov [r8 + FIBER_CONTEXT_R12], r12
    mov [r8 + FIBER_CONTEXT_R13], r13
    mov [r8 + FIBER_CONTEXT_R14], r14
    mov [r8 + FIBER_CONTEXT_R15], r15

    /* Save the return address and the caller's stack pointer */
    mov rax, [rsp]
    mov [r8 + FIBER_CONTEXT_RIP], rax
    lea rax, [rsp + 8]
    mov [r8 + FIBER_CONTEXT_RSP], rax

    /* Save MXCSR and the non-volatile XMM registers.
       Note: the x87 state is not switched (FIBER_FLAG_FLOAT_SWITCH) and the
       volatile XMM0-5 are not preserved, matching the x64 calling convention. */
    stmxcsr [r8 + FIBER_CONTEXT_MXCSR]
    movdqu [r8 + FIBER_CONTEXT_XMM6], xmm6
    movdqu [r8 + FIBER_CONTEXT_XMM6 + 16], xmm7
    movdqu [r8 + FIBER_CONTEXT_XMM6 + 32], xmm8
    movdqu [r8 + FIBER_CONTEXT_XMM6 + 48], xmm9
    movdqu [r8 + FIBER_CONTEXT_XMM6 + 64], xmm10
    movdqu [r8 + FIBER_CONTEXT_XMM6 + 80], xmm11
    movdqu [r8 + FIBER_CONTEXT_XMM6 + 96], xmm12
    movdqu [r8 + FIBER_CONTEXT_XMM6 + 112], xmm13
    movdqu [r8 + FIBER_CONTEXT_XMM6 + 128], xmm14
    movdqu [r8 + FIBER_CONTEXT_XMM6 + 144], xmm15

    /* Save the thread state into the old fiber */
    mov rax, [rdx + TEB_EXCEPTION_LIST]
    mov [r8 + FIBER_EXCEPTION_LIST], rax
    mov rax, [rdx + TEB_STACK_BASE]
    mov [r8 + FIBER_STACK_BASE], rax
    mov rax, [rdx + TEB_STACK_LIMIT]
    mov [r8 + FIBER_STACK_LIMIT], rax
    mov rax, [rdx + TEB_DEALLOCATION_STACK]
    mov [r8 + FIBER_DEALLOCATION_STACK], rax
    mov rax, [rdx + TEB_ACTIVATION_CONTEXT_STACK_POINTER]
    mov [r8 + FIBER_ACTIVATION_CONTEXT_STACK_POINTER], rax
    mov rax, [rdx + TEB_FLS_DATA]
    mov [r8 + FIBER_FLS_DATA], rax
    mov eax, [rdx + TEB_GUARANTEED_STACK_BYTES]
    mov [r8 + FIBER_GUARANTEED_STACK_BYTES], eax

    /* Make the new fiber the current one (rcx) */
    mov [rdx + TEB_FIBER_DATA], rcx

    /* Load the thread state from the new fiber */
    mov rax, [rcx + FIBER_EXCEPTION_LIST]
    mov [rdx + TEB_EXCEPTION_LIST], rax
    mov rax, [rcx + FIBER_STACK_BASE]
    mov [rdx + TEB_STACK_BASE], rax
    mov rax, [rcx + FIBER_STACK_LIMIT]
    mov [rdx + TEB_STACK_LIMIT], rax
    mov rax, [rcx + FIBER_DEALLOCATION_STACK]
    mov [rdx + TEB_DEALLOCATION_STACK], rax
    mov rax, [rcx + FIBER_ACTIVATION_CONTEXT_STACK_POINTER]
    mov [rdx + TEB_ACTIVATION_CONTEXT_STACK_POINTER], rax
    mov rax, [rcx + FIBER_FLS_DATA]
    mov [rdx + TEB_FLS_DATA], rax
    mov eax, [rcx + FIBER_GUARANTEED_STACK_BYTES]
    mov [rdx + TEB_GUARANTEED_STACK_BYTES], eax

    /* Restore MXCSR and the non-volatile XMM registers */
    movdqu xmm6, [rcx + FIBER_CONTEXT_XMM6]
    movdqu xmm7, [rcx + FIBER_CONTEXT_XMM6 + 16]
    movdqu xmm8, [rcx + FIBER_CONTEXT_XMM6 + 32]
    movdqu xmm9, [rcx + FIBER_CONTEXT_XMM6 + 48]
    movdqu xmm10, [rcx + FIBER_CONTEXT_XMM6 + 64]
    movdqu xmm11, [rcx + FIBER_CONTEXT_XMM6 + 80]
    movdqu xmm12, [rcx + FIBER_CONTEXT_XMM6 + 96]
    movdqu xmm13, [rcx + FIBER_CONTEXT_XMM6 + 112]
    movdqu xmm14, [rcx + FIBER_CONTEXT_XMM6 + 128]
    movdqu xmm15, [rcx + FIBER_CONTEXT_XMM6 + 144]
    ldmxcsr [rcx + FIBER_CONTEXT_MXCSR]

    /* Restore non-volatile integer registers */
    mov rbx, [rcx + FIBER_CONTEXT_RBX]
    mov rbp, [rcx + FIBER_CONTEXT_RBP]
    mov rsi, [rcx + FIBER_CONTEXT_RSI]
    mov rdi, [rcx + FIBER_CONTEXT_RDI]
    mov r12, [rcx + FIBER_CONTEXT_R12]
    mov r13, [rcx + FIBER_CONTEXT_R13]
    mov r14, [rcx + FIBER_CONTEXT_R14]
    mov r15, [rcx + FIBER_CONTEXT_R15]

    /* Switch to the new stack and jump to where the fiber left off */
    mov rsp, [rcx + FIBER_CONTEXT_RSP]
    jmp qword ptr [rcx + FIBER_CONTEXT_RIP]
ENDFUNC

END