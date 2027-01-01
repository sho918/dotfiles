if not status is-interactive; or not set -q REX_BLOCK
    return
end

# Keep the original multiline input in this shell only.
function __rex_remember_command --on-event fish_postexec
    set -g __rex_last_command "$argv[1]"
end

function __rex_copy_command --argument-names mode
    set -q __rex_last_command; or return 1
    set -l lines (rex --autostart=false capture --block "$REX_BLOCK" --unwrap --trim | tail -n 5000)
    test "$pipestatus[1]" = 0; and set -q lines[2]; or return 1

    # Locate the two most recent theme-sankaku prompts, ignoring the right prompt.
    set -l end_line
    set -l start_line
    for i in (seq (count $lines) -1 1)
        if string match -rq ' ▹( |$)' -- "$lines[$i]"
            if set -q end_line[1]
                set start_line $i
                break
            end
            set end_line $i
        end
    end
    set -q start_line[1]; or return 1

    set -l input (string split \n -- "$__rex_last_command")
    set -l first_output (math $start_line + (count $input))
    test $first_output -le $end_line; or return 1

    # Fail closed if the rendered input no longer matches the command.
    set -l rendered (string replace -r '^.*? ▹ ?' '' -- "$lines[$start_line]")
    set -l first (string escape --style=regex -- (string trim -r -- "$input[1]"))
    string match -rq -- "^$first"'( +[^|]* \| .*)?$' "$rendered"; or return 1
    set -l i $start_line
    for line in $input[2..]
        set i (math $i + 1)
        test "$(string trim -- "$lines[$i]")" = "$(string trim -- "$line")"; or return 1
    end

    set -l result
    if test "$mode" = both
        set result "$__rex_last_command"
    end
    if test $first_output -lt $end_line
        set -l last_output (math $end_line - 1)
        set -a result $lines[$first_output..$last_output]
    end
    # fish marks an unterminated line before it redraws the prompt.
    if string match -rq '⏎.* ▹( |$)' -- "$lines[$end_line]"
        set -a result (string replace -r '⏎.*$' '' -- "$lines[$end_line]")
    end
    begin
        if set -q result[1]
            printf %s "$result[1]"
            if set -q result[2]
                printf '\n%s' $result[2..]
            end
        end
    end | pbcopy
end

for mode in default insert
    bind -M $mode \e\[25~ '__rex_copy_command output'
    bind -M $mode \e\[26~ '__rex_copy_command both'
end
