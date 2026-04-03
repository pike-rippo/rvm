; 0x00 - 0x04

;;; %R1: path ptr
;;; %R2: path length
;;; %R3: flag
;;; -> %R0: -1 or FD
.global_define SYS_OPEN 0x01

;;; %R0: FD
;;; -> %R0: 0 on success
.global_define SYS_CLOSE 0x02

;;; %R1: FD
;;; %R2: char* buffer
;;; %R3: buffer size
;;; -> %R0: actual read bytes
.global_define SYS_READ 0x03

;;; %R1: FD
;;; %R2: char* ptr
;;; %R3: buffer size
;;; -> %R0: actual written bytes
.global_define SYS_WRITE 0x04

.global_define STDIN 0
.global_define STDOUT 1
.global_define STDERR 2

; openOptions
.global_define O_READ_ONLY 0x0000
.global_define O_WRITE_ONLY 0x0001
.global_define O_READ_WRITE 0x0002
.global_define O_CREATE 0x0040
.global_define O_TRUNCATE 0x0200
.global_define O_APPEND 0x0400
