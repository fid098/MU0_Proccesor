;Name: Fidel Ehirim
;Last changed: 28/11/2025
;Project overview:
;Password program with strength checker AND multiple password slots
;Attempt counter with lockout
;Press 1-3 to select slot, F to save, E to enter, A to clear current slot
;Strength displayed as WEAK, FAIR, or GOOD when saving
;Displays slot number on leftmost display
;WEAK(Red lights, error_tone): if all same digits (0000,5555) or sequential(0456,9876,6543)
;FAIR(amber lights, medium_tone): contains digit pairs (0044, 5577)
;GOOD(green lights, success success tone): No obvious pattern
;SECURITY: 3 failed attempts = system lockout, press simple_buttons to unlock 
;how to use
;select a slot: press 1,2,or 3
;enter password: use keys: 0, 4-9 to enter 4 digit (1,2,3 are for slot selection)
;Save: press F (shows strength rating, then "SAVED0")
;test password: enter 4 digits and press E
;clear: A to clear current slot's password 
;unlock: press simple_buttons after lockout
;Err-01: not enough digits 
;Err-02: no password saved

; Peripherals and constants
lights EQU &FFF
buzzer_control EQU &FFD
buzzer_busy EQU &FF3
keypad EQU &FF2
display_0 EQU &FF5
display_1 EQU &FF6
display_2 EQU &FF7
display_3 EQU &FF8
display_4 EQU &FF9
display_5 EQU &FFA
simple_buttons EQU &FF0

max_digits DEFW &0004
max_attempts DEFW &0003

;---------------------------------------------

start
    ; Initialize all slots
    LDA acc_zero
    STA saved_password_1
    STA saved_password_2
    STA saved_password_3
    STA entered_password
    STA password_length
    STA attempt_count
    STA locked_out
    
    ; Default to slot 1
    LDA acc_one
    STA current_slot
    
    LDA light_off
    STA lights 
    
    JMP clear_display_with_slot
    
main
    ; Check if system is locked out
    LDA locked_out
    SUB acc_zero   ;if locked out continue to wait_for_key_input
    JNE check_unlock   ;if not locked out check_unlock
    
wait_for_key_input
    LDA keypad
    STA keypad_val
    JNE key_pressed
    JMP wait_for_key_input

check_unlock
    ; System locked, only simple_buttons can unlock
    LDA simple_buttons
    STA button_val     ;checking if button was pressed
    JNE check_button_unlock     
    JMP check_unlock

check_button_unlock
    LDA button_val
    SUB acc_zero    
    JNE unlock_system          ;if button was pressed jump to unlock_system
    JMP show_locked_message    ;if button was not pressed go to show_locked_message

show_locked_message
    ; Wait for button release then show locked message again
    LDA simple_buttons
    SUB acc_zero
    JNE show_locked_message
    
    ; Display "LOCKED" message
    LDA seg_L
    STA display_5
    LDA seg_O
    STA display_4
    LDA seg_C
    STA display_3
    LDA seg_K
    STA display_2
    LDA seg_E
    STA display_1
    LDA seg_D
    STA display_0
    
    LDA error_led
    STA lights
    
    JMP check_unlock   ;loops back to check if it has been unlocked 

unlock_system
    ; Wait for button release
    LDA simple_buttons
    SUB acc_zero
    JNE unlock_system
    
    ; Reset lockout
    LDA acc_zero    ;makes locked_out = 0 (unlocked)
    STA locked_out
    STA attempt_count   ;resets the number of attempts 
    
wait_unlock_buzzer
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_unlock_buzzer
    
    LDA tone_win
    STA buzzer_control
    
    LDA correct_led
    STA lights
    
    ; Display "UNLOCK"
    LDA seg_U
    STA display_5
    LDA seg_N
    STA display_4
    LDA seg_L
    STA display_3
    LDA seg_O
    STA display_2
    LDA seg_C
    STA display_1
    LDA seg_K
    STA display_0

wait_unlock_tone
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_unlock_tone
    
    LDA light_off
    STA lights
    
    JMP clear_display_with_slot
    
key_pressed
    ; Check for slot selection (1, 2, 3)
    LDA keypad_val
    SUB key_1_val
    JNE check_slot_2
    JMP select_slot_1
    
check_slot_2
    LDA keypad_val
    SUB key_2_val
    JNE check_slot_3
    JMP select_slot_2
    
check_slot_3
    LDA keypad_val
    SUB key_3_val
    JNE check_A
    JMP select_slot_3
    
check_A
    LDA keypad_val
    SUB key_A_val
    JNE check_F
    JMP clear_password
    
check_F
    LDA keypad_val   
    SUB key_F_val  
    JNE check_E
    
    ;check if the max digits have been entered, if not jump to save error 
    LDA password_length
    SUB max_digits
    JNE save_error
    JMP check_strength
    
check_E 
    LDA keypad_val
    SUB key_E_val   ;if not E jump to check_digits
    JNE check_digits

    ;checks if the max digits have been entered if not jump to enter_error_length
    LDA password_length
    SUB max_digits   
    JNE enter_error_length

    ; Check if current slot has saved password
    JMP load_saved_password_for_check

    ;in load_saved_password_for_check it checks which slot i am and loads the appropriate password into a temp 
    ;then jumps to after_load_check 
    
after_load_check
    ;checks if there is a password saved if not jump to enter_error_no_password 
    LDA temp_saved
    SUB acc_zero
    JNE check_password   ;if there is jump to check_password 
    JMP enter_error_no_password
    
check_digits
    LDA keypad_val
    STA temp
    
    ; Check if it's 0 or 4-9 (valid digits for password entry)
    LDA temp
    SUB key_0_val
    JNE try_4
    LDA acc_zero
    JMP process_digit
    
try_4
    LDA temp
    SUB key_4_val
    JNE try_5
    LDA acc_four
    JMP process_digit
    
try_5
    LDA temp
    SUB key_5_val
    JNE try_6
    LDA acc_five
    JMP process_digit
    
try_6
    LDA temp
    SUB key_6_val
    JNE try_7
    LDA acc_six
    JMP process_digit
    
try_7
    LDA temp
    SUB key_7_val
    JNE try_8
    LDA acc_seven
    JMP process_digit
    
try_8
    LDA temp
    SUB key_8_val
    JNE try_9
    LDA acc_eight
    JMP process_digit
    
try_9
    LDA temp
    SUB key_9_val
    JNE invalid_key
    LDA acc_nine
    JMP process_digit

invalid_key
    JMP main

; Slot selection routines
;if 1 was entered it jumps to select_slot_1
select_slot_1
    LDA keypad
    SUB acc_zero
    JNE select_slot_1
    
    LDA acc_one
    STA current_slot   ;loads current_slot with one and jumps to show_slot_selected 
    JMP show_slot_selected
    
;if 2 was entered it jumps to select_slot_2
select_slot_2
    LDA keypad
    SUB acc_zero
    JNE select_slot_2
    
    LDA acc_two
    STA current_slot
    JMP show_slot_selected
    
select_slot_3
    LDA keypad
    SUB acc_zero
    JNE select_slot_3
    
    LDA acc_three
    STA current_slot
    JMP show_slot_selected

show_slot_selected
    ; Reset entered password when switching slots
    LDA acc_zero
    STA entered_password
    STA password_length
    
wait_slot_buzzer
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_slot_buzzer
    
    LDA tone_c_4
    STA buzzer_control
    
    LDA small_correct
    STA lights
    
    ; Display "SLOT X0"
    LDA seg_S
    STA display_5
    LDA seg_L
    STA display_4
    LDA seg_O
    STA display_3
    LDA seg_T
    STA display_2
    
    ; Show slot number
    LDA current_slot      ;checks which slot i am in then loads the segment pattern to the display 
    SUB acc_one
    JNE show_slot_2_num
    LDA seg_1
    STA display_1
    JMP finish_slot_display
    
show_slot_2_num
    LDA current_slot
    SUB acc_two
    JNE show_slot_3_num
    LDA seg_2
    STA display_1
    JMP finish_slot_display
    
show_slot_3_num
    LDA seg_3
    STA display_1
    
finish_slot_display    ;this just adds 0 to the end of the display 
    LDA seg_0
    STA display_0
    
wait_slot_tone
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_slot_tone
    
    LDA light_off
    STA lights
    
    JMP clear_display_with_slot      ;after displaying the slot number i jump to clear_display_with_slot which shows 0s and the slot number 

process_digit
    ;save the digit 
    ;the keypad entry was loaded in try_4-9
    STA keypad_digit 

    ;first check if already at max length before storing 
    LDA password_length
    SUB max_digits
    JNE store_digit_check
    ;already at 4 digits, ignore this key press 
    JMP wait_digit_release

store_digit_check
    ;Store individual digits for strength checking based on current length 
    ;depending on the password length store the keypad_digit at the appropriate digit_0 till digit_3
    LDA password_length
    SUB acc_zero
    JNE store_digit_1
    LDA keypad_digit
    STA digit_0
    JMP add_digit
    
store_digit_1
    LDA password_length
    SUB acc_one
    JNE store_digit_2
    LDA keypad_digit
    STA digit_1
    JMP add_digit
    
store_digit_2
    LDA password_length
    SUB acc_two
    JNE store_digit_3
    LDA keypad_digit
    STA digit_2
    JMP add_digit
    
store_digit_3
    LDA keypad_digit
    STA digit_3
    
add_digit
    ;this is the addition/storage subroutine 
    ;to add P(entered digit) = (10 * P) + new digit entered so i add 8*p and 2*p 
    LDA entered_password 
    STA temp
    
    LDA temp
    ADD temp
    STA temp_x2
    
    LDA temp_x2
    ADD temp_x2
    STA temp_x4
    
    LDA temp_x4
    ADD temp_x4
    STA temp_x8
    
    LDA temp_x8
    ADD temp_x2
    ADD keypad_digit
    STA entered_password
    
    LDA password_length   ;increment the password length 
    ADD acc_one
    STA password_length

    ;jump to display_digit_lookup which shows the digit on the display 
    JMP display_digit_lookup
    
after_display
    JMP wait_digit_release

display_digit_lookup
;this converts the keypad_digit to a 7 segment pattern 
    LDA keypad_digit   
    SUB acc_zero
    JNE seg_check_4
    LDA seg_0
    ;load the segment pattern and jump to write_to_display 
    JMP write_to_display
    
seg_check_4
    LDA keypad_digit
    SUB acc_four
    JNE seg_check_5
    LDA seg_4
    JMP write_to_display
    
seg_check_5
    LDA keypad_digit
    SUB acc_five
    JNE seg_check_6
    LDA seg_5
    JMP write_to_display
    
seg_check_6
    LDA keypad_digit
    SUB acc_six
    JNE seg_check_7
    LDA seg_6
    JMP write_to_display
    
seg_check_7
    LDA keypad_digit
    SUB acc_seven
    JNE seg_check_8
    LDA seg_7
    JMP write_to_display
    
seg_check_8
    LDA keypad_digit
    SUB acc_eight
    JNE seg_check_9
    LDA seg_8
    JMP write_to_display
    
seg_check_9
    LDA seg_9

write_to_display
    ;store the loaded segment pattern to a temporary pattern
    ;then write the appropriate slot at the start of the display 
    STA temp_pattern
    ; Show slot number on display_5
    LDA current_slot
    SUB acc_one
    JNE write_slot_2
    LDA seg_1
    STA display_5
    JMP write_password_digit
    
write_slot_2
    LDA current_slot
    SUB acc_two
    JNE write_slot_3
    LDA seg_2
    STA display_5
    JMP write_password_digit
    
write_slot_3
    LDA seg_3
    STA display_5
    
;after writing the slot number write the password digit after that 
write_password_digit
    ;check what display to place the number depending on the password_length 
    ;jump to after_display after to wait_digit_release
    LDA password_length
    SUB acc_one
    JNE disp_check_2
    LDA temp_pattern
    STA display_4
    JMP after_display
    
disp_check_2
    LDA password_length
    SUB acc_two
    JNE disp_check_3
    LDA temp_pattern
    STA display_3
    JMP after_display
    
disp_check_3
    LDA password_length
    SUB acc_three
    JNE disp_check_4
    LDA temp_pattern
    STA display_2
    JMP after_display
    
disp_check_4
    LDA temp_pattern
    STA display_1
    JMP after_display

wait_digit_release
    LDA keypad
    SUB acc_zero
    JNE wait_digit_release
    JMP main

; Password strength checker
check_strength
    LDA keypad
    SUB acc_zero
    JNE check_strength
    
    ;password strenght: 0 for weak, 1 for fair, 2 for strong 
    LDA acc_zero
    STA strength_score   ;we start off as the strenght score being weak 
    
    ; Check for all same digits (e.g., 0000, 5555)
    LDA digit_0
    SUB digit_1
    JNE check_sequential
    LDA digit_1
    SUB digit_2
    JNE check_sequential
    LDA digit_2
    SUB digit_3
    JNE check_sequential
    ; All same = WEAK
    JMP strength_weak

    ;when we find out it is weak we jump to strength_week which loads strength_score with 0 and goes to display_strenght 
    
check_sequential
    ; Check for ascending sequence (e.g., 0456, 4567)
    LDA digit_1
    SUB digit_0
    SUB acc_one
    JNE check_descending
    LDA digit_2
    SUB digit_1
    SUB acc_one
    JNE check_descending
    LDA digit_3
    SUB digit_2
    SUB acc_one
    JNE check_descending
    ; Sequential = WEAK
    JMP strength_weak
    
check_descending
    ; Check for descending sequence (e.g., 9876, 7654)
    LDA digit_0
    SUB digit_1
    SUB acc_one
    JNE check_pairs
    LDA digit_1
    SUB digit_2
    SUB acc_one
    JNE check_pairs
    LDA digit_2
    SUB digit_3
    SUB acc_one
    JNE check_pairs
    ; Descending = WEAK
    JMP strength_weak
    
check_pairs
    ;if there are any pairs anywhere in the password it is a fair password, so we check how many pairs we have 
    LDA acc_zero
    STA temp  ; Use temp as pair counter
    
    ; Check digits 0-1
    LDA digit_0
    SUB digit_1
    JNE check_pair_12
    LDA temp
    ADD acc_one
    STA temp
    
check_pair_12
    ; Check digits 1-2
    LDA digit_1
    SUB digit_2
    JNE check_pair_23
    LDA temp
    ADD acc_one
    STA temp
    
check_pair_23
    ; Check digits 2-3
    LDA digit_2
    SUB digit_3
    JNE evaluate_pairs
    LDA temp
    ADD acc_one
    STA temp
    
evaluate_pairs
    ; If any pairs found, it's FAIR
    LDA temp
    SUB acc_zero
    JNE strength_fair
    JMP strength_good

;we load the strenght_score and jump to display_strength
strength_weak
    LDA acc_zero
    STA strength_score
    JMP display_strength
    
strength_fair
    LDA acc_one
    STA strength_score
    JMP display_strength
    
strength_good
    LDA acc_two
    STA strength_score
    JMP display_strength

;we use the strength_score to find out what to display 
display_strength
wait_strength_buzzer
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_strength_buzzer
    
    ;weak 
    ; Different tone based on strength
    LDA strength_score
    SUB acc_zero
    JNE strength_fair_tone    ;if not zero jump to fair 
    LDA tone_error
    STA buzzer_control
    LDA error_led
    STA lights
    JMP show_strength_text   ;if weak, jump to show text on display 
    
    ;fair
strength_fair_tone
    LDA strength_score
    SUB acc_one
    JNE strength_good_tone
    LDA tone_c_4
    STA buzzer_control
    LDA saved_led
    STA lights
    JMP show_strength_text  ;if fair, jump to show text on display 
    
    ;strong
strength_good_tone
    LDA tone_win
    STA buzzer_control
    LDA correct_led
    STA lights
    
show_strength_text
    LDA strength_score
    SUB acc_zero
    JNE show_fair
    ; Display "WEAK00"
    LDA seg_W
    STA display_5
    LDA seg_E
    STA display_4
    LDA seg_A
    STA display_3
    LDA seg_K
    STA display_2
    LDA seg_0
    STA display_1
    STA display_0
    JMP wait_strength_tone   ;this turns off the lights and jumps to save the password to the appropriate slot 
    
show_fair
    LDA strength_score
    SUB acc_one
    JNE show_good
    ; Display "FAIR00"
    LDA seg_F
    STA display_5
    LDA seg_A
    STA display_4
    LDA seg_I
    STA display_3
    LDA seg_R
    STA display_2
    LDA seg_0
    STA display_1
    STA display_0
    JMP wait_strength_tone  ;this turns off the lights and jumps to save the password to the appropriate slot 
    
show_good
    ; Display "GOOD00"
    LDA seg_G
    STA display_5
    LDA seg_O
    STA display_4
    LDA seg_O
    STA display_3
    LDA seg_D
    STA display_2
    LDA seg_0
    STA display_1
    STA display_0
    
wait_strength_tone
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_strength_tone
    
    LDA light_off
    STA lights
    
    ; Now save the password to current slot
    JMP save_to_slot    

save_to_slot
    ; Save entered_password to the current slot
    LDA current_slot
    SUB acc_one
    JNE save_slot_2
    LDA entered_password   ;if slot 1 add save password to save_password_1
    STA saved_password_1   
    JMP finish_save    ;after saving jump to finish_save 
    
save_slot_2
    LDA current_slot
    SUB acc_two
    JNE save_slot_3
    LDA entered_password
    STA saved_password_2
    JMP finish_save
    
save_slot_3
    LDA entered_password
    STA saved_password_3
    
finish_save
;this just displays saved on the display with the sound and the lights 
wait_save_buzzer
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_save_buzzer
    
    LDA tone_win
    STA buzzer_control
    
    LDA saved_led
    STA lights 
    
    ; Display "SAVED0"
    LDA seg_S
    STA display_5
    LDA seg_A
    STA display_4
    LDA seg_V
    STA display_3
    LDA seg_E
    STA display_2
    LDA seg_D
    STA display_1
    LDA seg_0
    STA display_0

wait_save_tone
    LDA buzzer_busy
    SUB acc_zero 
    JNE wait_save_tone
    
    LDA acc_zero
    STA entered_password
    STA password_length
    
    LDA light_off
    STA lights
    
    ;after displaying saved, it changes to showing 0s and the slot number 
    JMP clear_display_with_slot
    
save_error    ;this is for if not enough digits have been entered 
    LDA keypad
    SUB acc_zero
    JNE save_error
    JMP show_error_digits

clear_password
    LDA keypad
    SUB acc_zero
    JNE clear_password
    
    ; Clear current slot 
    LDA current_slot
    SUB acc_one
    JNE clear_slot_2
    LDA acc_zero
    STA saved_password_1
    JMP clear_finish
    
clear_slot_2
    LDA current_slot
    SUB acc_two
    JNE clear_slot_3
    LDA acc_zero
    STA saved_password_2
    JMP clear_finish
    
clear_slot_3
    LDA acc_zero
    STA saved_password_3
    
clear_finish
    LDA acc_zero
    STA entered_password
    STA password_length
    
wait_clear_buzzer
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_clear_buzzer
    
    LDA tone_c_4
    STA buzzer_control
    
    LDA small_correct
    STA lights 
    
    ; Display "CLEAR0"
    LDA seg_C
    STA display_5
    LDA seg_L
    STA display_4
    LDA seg_E
    STA display_3
    LDA seg_A
    STA display_2
    LDA seg_R
    STA display_1
    LDA seg_0
    STA display_0
    
wait_clear_tone
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_clear_tone
    
    LDA light_off
    STA lights
    
    JMP clear_display_with_slot

clear_display_with_slot
    ; Show slot number on display_5
    LDA current_slot
    SUB acc_one
    JNE clear_slot_2_disp
    LDA seg_1
    STA display_5
    JMP clear_rest
    
clear_slot_2_disp
    LDA current_slot
    SUB acc_two
    JNE clear_slot_3_disp
    LDA seg_2
    STA display_5
    JMP clear_rest
    
clear_slot_3_disp
    LDA seg_3
    STA display_5
    
clear_rest
    LDA seg_0
    STA display_0
    STA display_1
    STA display_2
    STA display_3
    STA display_4
    JMP main

load_saved_password_for_check
;it checks which slot i am and loads the appropriate password into a temp
    LDA current_slot
    SUB acc_one
    JNE load_slot_2
    LDA saved_password_1
    STA temp_saved
    JMP after_load_check
    
load_slot_2
    LDA current_slot
    SUB acc_two
    JNE load_slot_3
    LDA saved_password_2
    STA temp_saved
    JMP after_load_check
    
load_slot_3
    LDA saved_password_3
    STA temp_saved
    JMP after_load_check

check_password 
;after checking if there is a password saved, it takes us here 
    LDA keypad
    SUB acc_zero
    JNE check_password

    LDA entered_password
    SUB temp_saved   ;temp saved is the saved password for the particular slot 
    JNE password_wrong 
    JMP password_correct

password_correct
    ; Reset attempt counter on correct password
    LDA acc_zero
    STA attempt_count
    
wait_correct_buzzer
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_correct_buzzer

    LDA tone_win
    STA buzzer_control

    LDA correct_led
    STA lights

    ; Display "RIGHT0"
    LDA seg_R
    STA display_5
    LDA seg_I
    STA display_4
    LDA seg_G
    STA display_3
    LDA seg_H
    STA display_2
    LDA seg_T
    STA display_1
    LDA seg_0
    STA display_0

wait_correct_tone
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_correct_tone

    LDA acc_zero
    STA entered_password
    STA password_length

    LDA light_off
    STA lights

    JMP clear_display_with_slot

password_wrong
    ; Increment attempt counter
    LDA attempt_count
    ADD acc_one
    STA attempt_count
    
    ; Check if max attempts reached
    LDA attempt_count
    SUB max_attempts
    JNE show_wrong_with_attempts   ;if not at the max attempts show the attempts left after showing wrong 
    JMP trigger_lockout  ;if at the max attempts, lockout 

show_wrong_with_attempts
wait_wrong_buzzer
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_wrong_buzzer

    LDA tone_error
    STA buzzer_control

    LDA error_led
    STA lights 

    ; Display "WRONG" + attempt number
    LDA seg_W
    STA display_5
    LDA seg_R
    STA display_4
    LDA seg_O
    STA display_3
    LDA seg_N
    STA display_2
    LDA seg_G
    STA display_1
    
    ; Show attempt number on display_0
    LDA attempt_count
    SUB acc_one
    JNE wrong_attempt_2
    LDA seg_1
    STA display_0
    JMP wait_wrong_tone
    
wrong_attempt_2
    LDA attempt_count
    SUB acc_two
    JNE wrong_attempt_3
    LDA seg_2
    STA display_0
    JMP wait_wrong_tone
    
wrong_attempt_3
    LDA seg_3
    STA display_0

wait_wrong_tone
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_wrong_tone

    LDA light_off
    STA lights 

    LDA delay_outer_count
    STA delay_outer

delay_outer_loop
    LDA delay_inner_count
    STA delay_inner

delay_inner_loop
    LDA delay_inner
    SUB acc_one
    STA delay_inner
    JNE delay_inner_loop

    LDA delay_outer
    SUB acc_one
    STA delay_outer
    JNE delay_outer_loop

    LDA acc_zero
    STA entered_password
    STA password_length

wait_key_release_after_wrong
    LDA keypad
    SUB acc_zero
    JNE wait_key_release_after_wrong

    JMP clear_display_with_slot

trigger_lockout
    ; Set lockout flag
    LDA acc_one
    STA locked_out
    
wait_lockout_buzzer
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_lockout_buzzer
    
    ; Long error tone
    LDA tone_error
    STA buzzer_control
    
    LDA error_led
    STA lights
    
    ; Display "LOCKED"
    LDA seg_L
    STA display_5
    LDA seg_O
    STA display_4
    LDA seg_C
    STA display_3
    LDA seg_K
    STA display_2
    LDA seg_E
    STA display_1
    LDA seg_D
    STA display_0

wait_lockout_tone
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_lockout_tone
    
    ; Keep lights on
    LDA error_led
    STA lights
    
    ; Wait for key release
    LDA keypad
    SUB acc_zero
    JNE wait_lockout_tone
    
    ; Clear entered password
    LDA acc_zero
    STA entered_password
    STA password_length
    
    ; Return to main (will immediately go to lockout check)
    JMP main

; Error handling with specific messages
enter_error_length
    LDA keypad
    SUB acc_zero
    JNE enter_error_length
    JMP show_error_digits  ;if there are not enough digits 

enter_error_no_password
    LDA keypad
    SUB acc_zero
    JNE enter_error_no_password
    JMP show_error_empty   ;if there is no password saved

show_error_digits
wait_error1_buzzer
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_error1_buzzer
    
    LDA tone_error
    STA buzzer_control
    
    LDA error_led
    STA lights
    
    ; Display "ERR-01" (Not enough digits)
    LDA seg_E
    STA display_5
    LDA seg_R
    STA display_4
    LDA seg_R
    STA display_3
    LDA seg_dash
    STA display_2
    LDA seg_0
    STA display_1
    LDA seg_1
    STA display_0
    
wait_error1_tone
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_error1_tone
    
    LDA acc_zero
    STA entered_password
    STA password_length
    
    LDA light_off
    STA lights
    
    JMP clear_display_with_slot

show_error_empty
wait_error2_buzzer
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_error2_buzzer
    
    LDA tone_error
    STA buzzer_control
    
    LDA error_led
    STA lights
    
    ; Display "ERR-02" (No password saved)
    LDA seg_E
    STA display_5
    LDA seg_R
    STA display_4
    LDA seg_R
    STA display_3
    LDA seg_dash
    STA display_2
    LDA seg_0
    STA display_1
    LDA seg_2
    STA display_0
    
wait_error2_tone
    LDA buzzer_busy
    SUB acc_zero
    JNE wait_error2_tone
    
    LDA acc_zero
    STA entered_password
    STA password_length
    
    LDA light_off
    STA lights
    
    JMP clear_display_with_slot

;--------------------------------
; Data section
acc_zero DEFW &0000
acc_one DEFW &0001
acc_two DEFW &0002
acc_three DEFW &0003
acc_four DEFW &0004
acc_five DEFW &0005
acc_six DEFW &0006
acc_seven DEFW &0007
acc_eight DEFW &0008
acc_nine DEFW &0009


; 7-segment patterns
seg_0 DEFW &003F
seg_1 DEFW &0006
seg_2 DEFW &005B
seg_3 DEFW &004F
seg_4 DEFW &0066
seg_5 DEFW &006D
seg_6 DEFW &007D
seg_7 DEFW &0007
seg_8 DEFW &007F
seg_9 DEFW &006F

; Letter patterns
seg_S DEFW &00ED
seg_A DEFW &00F7
seg_V DEFW &003E
seg_E DEFW &00F9
seg_D DEFW &090F
seg_W DEFW &123E
seg_R DEFW &20F3
seg_O DEFW &003F
seg_N DEFW &0936
seg_G DEFW &00BD
seg_I DEFW &1209
seg_H DEFW &00F6
seg_T DEFW &1201
seg_C DEFW &0039
seg_L DEFW &0038
seg_K DEFW &0076
seg_F DEFW &00F1
seg_U DEFW &003E
seg_dash DEFW &0040

; LED patterns
correct_led DEFW &0131
saved_led DEFW &0242
error_led DEFW &048C
light_off DEFW &0000
small_correct DEFW &0001

; Buzzer tones
tone_win DEFW &8700
tone_error DEFW &8409
tone_c_4 DEFW &8501

; Keypad values
key_0_val DEFW &0001
key_1_val DEFW &0002
key_2_val DEFW &0004
key_3_val DEFW &0008
key_4_val DEFW &0010
key_5_val DEFW &0020
key_6_val DEFW &0040
key_7_val DEFW &0080
key_8_val DEFW &0100
key_9_val DEFW &0200
key_A_val DEFW &0400
key_B_val DEFW &0800
key_E_val DEFW &4000
key_F_val DEFW &8000

; Variables - Multiple slots
saved_password_1 DEFW &0000   ;slot for password1
saved_password_2 DEFW &0000   ;slot for password2
saved_password_3 DEFW &0000   ;slot for password3
current_slot DEFW &0001    ;holds the current slot, starts off as 1
temp_saved DEFW &0000   ;holds the password before storing in the right slot

; Password entry variables
entered_password DEFW &0000     ;holds the entered password
password_length DEFW &0000      ;holds the length of the password used in placing the segment on the display

; Strength checking variables
digit_0 DEFW &0000    ;used in checking the strength
digit_1 DEFW &0000    ;used in checking the strength
digit_2 DEFW &0000    ;used in checking the strength 
digit_3 DEFW &0000    ;used in checking the strength
strength_score DEFW &0000   ;used to hold the value that is used to determine the strength 

; Security variables
attempt_count DEFW &0000
locked_out DEFW &0000    

; Temporary variables
temp DEFW &0000        ;temporary variable 
temp_x2 DEFW &0000     ;used in addition to saved password
temp_x4 DEFW &0000     ;used in addition to saved password   
temp_x8 DEFW &0000     ;used in addition to saved password
keypad_val DEFW &0000    ;holds the keypad entered value
keypad_digit DEFW &0000   ;holds the digit value
temp_pattern DEFW &0000   ;holds the segment pattern currently being displayed

delay_outer DEFW &0000  ;delay value
delay_inner DEFW &0000  ;delay value
delay_outer_count DEFW &0100
delay_inner_count DEFW &0200


button_val DEFW &0000  ;stores the value of simple_buttons (1 if pressed, 0 if not pressed)