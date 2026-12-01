function fish_title
    if set -q argv[1]; and test -n "$argv[1]"
        echo $argv[1]
    else
        prompt_pwd -D 2
    end
end
