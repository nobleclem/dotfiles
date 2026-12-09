# DOTFILES CONFIG VARIABLES
sourcedotfiles="profile"
dotfiles="profile vimrc gitconfig gitignore zshrc"

case "`uname`" in 
    Darwin)
        TERM="xterm-color";
        ;;
    FreeBSD)
        TERM="xterm-color";
        ;;
    Linux)
        TERM="xterm-color";
        # i hates colors
        alias ls='ls --color=none'
        ;;
    *)
        TERM="vt102";
        ;;
esac
export TERM;

# interactive terminal
if [[ $- == *i* ]] && [[ -t 0 ]]; then
    stty erase '^?'
    # add hostname to terminal window
    printf '\033]0;%s\007' "$(hostname -s)"
fi

# SHELL SPECIFICS
case "`basename $SHELL`" in
    ash)
        ;;
    *)
        # enable ctrl-a/e line cursor move endings
        set -o emacs
        ;;
esac;

# used for determing current git branch
git_branch_prompt() {
    local branch=$(git symbolic-ref --short HEAD 2> /dev/null)
    if [ -n "${branch}" ]; then
        echo "($branch)";
    fi
}

# update PATH list
unset PATH
for pathDir in $HOME/builds/bin\
               $HOME/builds/packages/go/bin\
               /usr/local/bin\
               /sbin\
               /bin\
               /usr/sbin\
               /usr/bin\
               /usr/local/sbin\
               /usr/local/bin\
               /usr/local/mysql/bin\
               $HOME/bin
do
    if [ -d $pathDir ];then
        if [ "${PATH}" != "" ]; then
            PATH="${PATH}:";
        fi
        PATH="${PATH}$pathDir"
    fi
done
export PATH

function set_alias {
  local aliasName=$1
  local aliasPath=$2

  if [[ $aliasPath != "" && -x $aliasPath ]];  then
      alias $aliasName=$aliasPath
  fi
}

#set program aliases
set_alias tar /usr/sfw/bin/gtar
set_alias vi `which vim`

if command -v vim >/dev/null 2>&1; then
    VIM_MAJOR=$(vim --version | head -1 | awk '{print $5}' | cut -d. -f1)

    if [[ "$VIM_MAJOR" =~ ^[0-9]+$ ]] && (( VIM_MAJOR >= 9 )); then
        mkdir -p "$HOME/.vim/colors"

        for file in "$HOME"/dotfiles/vim/colors/*; do
            [[ -f "$file" ]] || continue

            LINK="$HOME/.vim/colors/$(basename -- "$file")"

            if [[ ! -e "$LINK" && ! -L "$LINK" ]]; then
                ln -s "$file" "$LINK"
            fi
        done
    fi
fi

#set command defaults
alias la='clear && ls -lh'
alias grep='grep -s'
alias wget='wget --content-disposition'

BLOCKSIZE=K;	export BLOCKSIZE
EDITOR=vim;   	export EDITOR
PAGER=less;  	export PAGER
COPY_EXTENDED_ATTRIBUTES_DISABLE=1;   export COPY_EXTENDED_ATTRIBUTES_DISABLE

ULIMIT=unlimited; export ULIMIT

# load bash_completion scripts
#if [ -d /etc/bash_completion.d ]; then
#    for f in /etc/bash_completion.d/*; do source $f; done
#fi

# import custom aliases (here so we can override for dotfiles updates)
if [ -r ~/.profile.local ] ; then
    source ~/.profile.local
fi

# bash command prompt
if [[ $(basename "$SHELL") == 'bash' ]]; then
    PS1='[\u@'"${PROMPT_HOST:-$(hostname -s)}"' \W]$(type -t git_branch_prompt >/dev/null && git_branch_prompt)\$ '
fi

# zsh command prompt
if [[ $(basename "$SHELL") == 'zsh' ]]; then
    setopt PROMPT_SUBST

    PROMPT='[%n@'"${PROMPT_HOST:-%m}"' %1~]$(type git_branch_prompt >/dev/null 2>&1 && git_branch_prompt)$ '
fi

### CHECK AND UPDATE DOTFILES ###
# find git repo
dotfilesdir=""
dotfilesbakdir=""
for file in $dotfiles; do
    symfile=$(readlink ~/.$file);
    if [ "$symfile" != "" ]; then
        tmpdirname=$(dirname $symfile);

        if [ "$dotfilesdir" == "" ] && [ "$tmpdirname" != "" ]; then
            dotfilesdir=$tmpdirname;
            dotfilesbakdir="${dotfilesdir}_bak"
        fi
    fi
done
# update dotfiles
if [ -n "$(command -v git)" ] && [ "$dotfilesdir" != "" ] && [ -d $dotfilesdir ]; then
    currdir=$(pwd);

    # move to dotfiles git directory
    cd $dotfilesdir

    # update tracking refs
    git remote update &> /dev/null

    # get versions
    LOCAL=$(git rev-parse @{0})
    REMOTE=$(git rev-parse @{u})

    # update required
    if [ $LOCAL != $REMOTE ]; then
        echo "=========================="
        echo "... UPDATING DOTFILES ..."
        echo "--------------------------"

        git pull

        # re-source files
        for file in $sourcedotfiles; do
            source ~/.$file
        done

        echo ""
        echo "=========================="
        echo "DOTFILES HAVE BEEN UPDATED"
        echo "=========================="
        echo ""
    fi

    cd ~

    # check symlinks
    for file in $dotfiles; do
        symfile=$(readlink .$file);

        if [ "$symfile" == "" ] || [ "$symfile" != "$dotfilesdir/$file" ]; then
            if [ -f .$file ]; then
                if [ ! -d ~/$dotfilesbakdir ]; then
                    mkdir -p ~/$dotfilesbakdir;
                fi

                mv .$file $dotfilesbakdir/
            fi

            ln -s $dotfilesdir/$file .$file
        fi
    done

    # go back to previous directory
    cd $currdir
fi
