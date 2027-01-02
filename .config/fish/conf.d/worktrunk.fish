# Git aliases run in a child process. Call the wt function directly so fish follows it.
function git --wraps git
    switch "$argv[1]"
        case co
            wt switch --branches --remotes $argv[2..]
        case cow
            wt switch --create $argv[2..]
        case main master
            wt switch '^' $argv[2..]
        case '*'
            command git $argv
    end
end
