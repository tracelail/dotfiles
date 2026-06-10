SHELL := /bin/bash
.PHONY: all packages zsh themes conky redshift apps personal help

all: packages zsh themes conky redshift  ## Run full install

help:  ## Show available commands
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36mmake %-10s\033[0m %s\n", $$1, $$2}'

# Reusable guards
# Usage: $(call safe_clone, /path/to/dir, https://repo.url)
# Usage: $(call safe_install, binary_name, install command)
define safe_clone
	[ -d $(1) ] && echo "$(1) already exists, skipping" || git clone $(2) $(1)
endef

define safe_install
	command -v $(1) > /dev/null 2>&1 && echo "$(1) already installed, skipping" || $(2)
endef


# ─── Packages ────────────────────────────────────────────────────────

packages:  ## Install all apt packages from packages.txt
	sudo apt update
	xargs sudo apt install -y < packages.txt


# ─── Shell ───────────────────────────────────────────────────────────
# Docs:  https://ohmyz.sh/#install
# Theme: https://github.com/Powerlevel9k/powerlevel9k#installation
# Fonts: https://powerline.readthedocs.io/en/latest/installation/linux.html#fonts-installation

zsh:  ## Install Oh My Zsh + Powerlevel9k + Powerline fonts
	$(call safe_clone, $$HOME/.oh-my-zsh, https://github.com/ohmyzsh/ohmyzsh.git)
	$(call safe_clone, $$HOME/powerlevel9k, https://github.com/Powerlevel9k/powerlevel9k.git --recursive)
	$(call safe_clone, /tmp/powerline-fonts, https://github.com/powerline/fonts.git --depth=1)
	cd /tmp/powerline-fonts && ./install.sh
	cd ~ && rm -rf /tmp/powerline-fonts
	chsh -s $$(which zsh)
	cp configs/zsh/.zshrc ~/.zshrc
	cp configs/zsh/.p10k.zsh ~/.p10k.zsh
	@echo ""
	@echo "MANUAL: Set terminal font to a Powerline font"
	@echo "        Preferences -> Profile -> Text -> uncheck system font"
	@echo "        Choose e.g. 'DejaVu Sans Mono for Powerline'"


# ─── Themes ──────────────────────────────────────────────────────────
# GTK Theme: https://www.gnome-look.org/p/1357889
# Icons:     https://github.com/vinceliuice/Tela-icon-theme

themes:  ## Install Orchis-Dark GTK theme + Tela icons
	mkdir -p ~/.local/share/themes
	cp -r configs/themes/Orchis-Dark ~/.local/share/themes/
	$(call safe_clone, /tmp/Tela-icon-theme, https://github.com/vinceliuice/Tela-icon-theme.git)
	cd /tmp/Tela-icon-theme && ./install.sh
	cd ~ && rm -rf /tmp/Tela-icon-theme
	@echo ""
	@echo "MANUAL: Apply in System Settings -> Themes"
	@echo "        Applications + Desktop -> Orchis-Dark"
	@echo "        Icons -> Tela"


# ─── Conky ───────────────────────────────────────────────────────────
# Theme:         https://www.gnome-look.org/p/1869486
# Install guide: https://malformed-blog.blogspot.com/2025/02/how-to-apply-theme.html

conky:  ## Install Mimosa Conky theme + autostart
	mkdir -p ~/.config/conky ~/.local/share/fonts ~/.config/autostart
	cp -r configs/conky/Mimosa ~/.config/conky/
	cp configs/conky/Mimosa/fonts/*.ttf ~/.local/share/fonts/
	sudo fc-cache -fv
	@printf '[Desktop Entry]\nType=Application\nName=Conky\nExec=bash -c "sleep 10 && cd ~/.config/conky/Mimosa && bash start.sh"\nStartupNotify=false\nTerminal=false\n' > ~/.config/autostart/conky.desktop
	@echo ""
	@echo "MANUAL: See README.md to configure weather API key and network interface"


# ─── Redshift ────────────────────────────────────────────────────────
# Docs: https://github.com/jonls/redshift

redshift:  ## Install Redshift night light config + enable autostart
	cp configs/redshift/redshift.conf ~/.config/redshift.conf
	sed -i 's/Hidden=true/Hidden=false/' ~/.config/autostart/redshift-gtk.desktop
	sed -i 's/X-GNOME-Autostart-enabled=false/X-GNOME-Autostart-enabled=true/' ~/.config/autostart/redshift-gtk.desktop


# ─── Apps ────────────────────────────────────────────────────────────
# Optional: run separately, not included in make all

apps:  ## Install VSCode, Brave, Discord via .deb (optional, personal machines)
	$(call safe_install, code, \
		curl -fsSL "https://code.visualstudio.com/sha/download?build=stable&os=linux-deb-x64" -o /tmp/vscode.deb && \
		sudo dpkg -i /tmp/vscode.deb && \
		sudo apt install -f -y && \
		rm /tmp/vscode.deb)

	$(call safe_install, brave-browser, \
		sudo curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg \
			https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg && \
		echo "deb [signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg] \
			https://brave-browser-apt-release.s3.brave.com/ stable main" | \
			sudo tee /etc/apt/sources.list.d/brave-browser.list && \
		sudo apt update && sudo apt install -y brave-browser)

	$(call safe_install, discord, \
		curl -fsSL "https://discord.com/api/download?platform=linux&format=deb" -o /tmp/discord.deb && \
		sudo dpkg -i /tmp/discord.deb && \
		sudo apt install -f -y && \
		rm /tmp/discord.deb)

	$(call safe_install, tldr, pipx install tldr)

	@echo "NOTE: Sign into VSCode with GitHub to sync extensions and settings"


# ─── Personal ────────────────────────────────────────────────────────
# Optional: personal machines only, not included in make all

personal:  ## Install personal tools e.g. syncthing (optional)
	$(call safe_install, syncthing, sudo apt install -y syncthing)
	@echo ""
	@echo "NOTE: Syncthing installed for personal file sync."
	@echo "      If a Nextcloud personal server is running, syncthing may be redundant."
	@echo "      Remove from this target and packages.txt when Nextcloud is set up."