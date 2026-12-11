{
  config,
  pkgs,
  lib,
  ...
}: let
  inherit (lib.generators) mkLuaInline;

  mkKeymaps = mode:
    lib.mapAttrsToList (key: spec:
      (
        if builtins.isList spec
        then {
          action = builtins.elemAt spec 0;
          desc = builtins.elemAt spec 1;
        }
        else spec
      )
      // {inherit key mode;});

  resizeTerminal = delta: ''
    function()
      local term = require('snacks').terminal.get(nil, {create = false})
      if term and term:win_valid() then
        vim.api.nvim_win_set_height(term.win, math.max(5, vim.api.nvim_win_get_height(term.win) + ${toString delta}))
      end
    end
  '';
in {
  vim = {
    package = pkgs.neovim-unwrapped;
    viAlias = false;
    vimAlias = true;
    enableLuaLoader = true;

    globals = {
      mapleader = " ";
      maplocalleader = "\\";
    };

    options = {
      number = true;
      relativenumber = true;
      signcolumn = "yes";
      cursorline = true;
      scrolloff = 8;
      clipboard = "unnamedplus";
      undofile = true;
      timeoutlen = 300;
      updatetime = 250;
      splitright = true;
      splitbelow = true;
      termguicolors = true;
      mouse = "a";
      wrap = true;
      linebreak = true;
      breakindent = true;
      splitkeep = "screen";
      inccommand = "split";
      laststatus = 3;
      showmode = false;
      winborder = "rounded";
      completeopt = "menu,menuone,noselect";
      list = true;
      listchars = "tab:» ,trail:·,nbsp:␣";
      foldlevel = 99;
      foldenable = false;

      tabstop = 2;
      shiftwidth = 2;
      expandtab = true;
      smartindent = true;
    };

    searchCase = "smart";

    autocmds = [
      {
        event = ["TextYankPost"];
        callback = mkLuaInline "function() vim.hl.on_yank({timeout = 150}) end";
      }
      {
        event = ["FocusGained" "BufEnter" "TermClose" "TermLeave"];
        command = "checktime";
      }
    ];

    # Language tools are installed by nvf presets; these serve UI/runtime features.
    extraPackages =
      (with pkgs; [
        chafa
        imagemagick
        ripgrep
        fd
        git
        lazygit
        diffutils
        direnv
      ])
      ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [pkgs.wl-clipboard]
      ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [pkgs.pngpaste];

    diagnostics = {
      enable = true;
      # Lint TSX/JSX like .ts: eslint_d only in projects with an ESLint config.
      nvim-lint.linters_by_ft = {
        typescriptreact = ["eslint_d"];
        javascriptreact = ["eslint_d"];
      };
      config = {
        underline = true;
        virtual_text = {
          spacing = 2;
          source = "if_many";
        };
        signs.text = mkLuaInline ''
          {
            [vim.diagnostic.severity.ERROR] = '󰅚 ',
            [vim.diagnostic.severity.WARN] = '󰀪 ',
            [vim.diagnostic.severity.INFO] = '󰋽 ',
            [vim.diagnostic.severity.HINT] = '󰌶 ',
          }
        '';
        update_in_insert = false;
        severity_sort = true;
        float = {
          border = "rounded";
          source = true;
        };
      };
    };

    lsp = {
      enable = true;
      formatOnSave = false;
      inlayHints.enable = true;
      # The keymaps below cover these; avoid a parallel, undocumented <leader>l layer.
      mappings = lib.genAttrs [
        "goToDefinition"
        "goToDeclaration"
        "goToType"
        "listImplementations"
        "listReferences"
        "nextDiagnostic"
        "previousDiagnostic"
        "openDiagnosticFloat"
        "documentHighlight"
        "listDocumentSymbols"
        "addWorkspaceFolder"
        "removeWorkspaceFolder"
        "listWorkspaceFolders"
        "listWorkspaceSymbols"
        "hover"
        "signatureHelp"
        "renameSymbol"
        "codeAction"
        "format"
        "toggleFormatOnSave"
      ] (_: null);
      # Skip whole-workspace `cargo check` on every save; run cargo check/clippy on demand.
      servers."rust-analyzer".settings."rust-analyzer".checkOnSave = false;
      servers.nixd.settings.nixd = let
        # Absolute: nixd resolves ./. against Neovim's working directory, not the project root.
        flake = ''(builtins.getFlake "${config.dotfiles.path}")'';
        home =
          if pkgs.stdenv.hostPlatform.isDarwin
          then "rivaldo@Rivaldos-MacBook-Pro"
          else "rivaldo@thinker";
      in {
        nixpkgs.expr = "import ${flake}.inputs.nixpkgs {}";
        options = {
          nixos.expr = "${flake}.nixosConfigurations.thinker.options";
          nix-darwin.expr = ''${flake}.darwinConfigurations."Rivaldos-MacBook-Pro".options'';
          home-manager.expr = ''${flake}.homeConfigurations."${home}".options'';
        };
      };
    };

    autocomplete.blink-cmp = {
      enable = true;
      friendly-snippets.enable = true;
      # Tab/S-Tab are defined below without nvf's auto-show-on-Tab behaviour.
      mappings = {
        next = null;
        previous = null;
      };
      setupOpts = {
        # Enter only accepts an explicitly selected item; otherwise it inserts a newline.
        completion.list.selection.preselect = false;
        signature.enabled = true;
        keymap = {
          "<Tab>" = ["select_next" "snippet_forward" "fallback"];
          "<S-Tab>" = ["select_prev" "snippet_backward" "fallback"];
          "<Down>" = ["select_next" "fallback"];
          "<Up>" = ["select_prev" "fallback"];
          "<C-n>" = ["select_next" "fallback"];
          "<C-p>" = ["select_prev" "fallback"];
          "<C-y>" = ["select_and_accept" "fallback"];
        };
      };
    };

    extraPlugins = {
      fff-nvim = {
        package = pkgs.vimPlugins.fff-nvim;
        setup = ''
          require('fff').setup({
            title = 'FFFiles',
            prompt = '>',
            max_results = 100,
            lazy_sync = true,
            grep = {
              modes = { 'plain', 'regex', 'fuzzy' },
              smart_case = true,
            },
          })
        '';
      };
    };

    utility = {
      oil-nvim = {
        enable = true;
        setupOpts = {
          default_file_explorer = true;
          cleanup_delay_ms = 2000;
          watch_for_changes = true;
          columns = ["icon"];
          keymaps."<C-h>" = false;
          float = {
            padding = 2;
            max_width = 0.7;
            max_height = 0.8;
            border = "rounded";
          };
          view_options.show_hidden = false;
          win_options.relativenumber = true;
        };
      };

      # Loads each project's .envrc (Nix devShell) so its LSPs, linters, and debuggers are on PATH.
      direnv.enable = true;

      motion.flash-nvim = {
        enable = true;
        # The default S would replace nvim-surround's visual S.
        mappings.treesitter = "<C-Space>";
      };

      grug-far-nvim.enable = true;

      diffview-nvim = {
        enable = true;
        setupOpts.keymaps = lib.genAttrs ["view" "file_panel" "file_history_panel"] (_: [
          ["n" "q" "<cmd>DiffviewClose<CR>" {desc = "Close Diffview";}]
        ]);
      };

      snacks-nvim = {
        enable = true;
        setupOpts = {
          image.enabled = true;
          input.enabled = true;
          bigfile.enabled = true;
          quickfile.enabled = true;
          notifier.enabled = true;
          statuscolumn.enabled = true;
          indent.enabled = true;
          scope.enabled = true;
          words.enabled = true;
          terminal = {
            shell = lib.getExe pkgs.fish;
            # Let Snacks choose a split for the shell and a float for commands.
            win.height = 0.3;
          };
          lazygit.win = {
            width = 0.9;
            height = 0.9;
          };
        };
      };
      surround = {
        enable = true;
        useVendoredKeybindings = false;
      };
      undotree.enable = true;
    };

    mini.ai = {
      enable = true;
      setupOpts.custom_textobjects = mkLuaInline ''
        {
          f = require('mini.ai').gen_spec.treesitter({ a = '@function.outer', i = '@function.inner' }),
          c = require('mini.ai').gen_spec.treesitter({ a = '@class.outer', i = '@class.inner' }),
          u = require('mini.ai').gen_spec.function_call(),
        }
      '';
    };

    session.persisted.enable = true;

    debugger.nvim-dap.ui.enable = true;

    navigation.harpoon = {
      enable = true;
      mappings = {
        markFile = "<leader>a";
        listMarks = "<C-e>";
        file1 = "<leader>1";
        file2 = "<leader>2";
        file3 = "<leader>3";
        file4 = "<leader>4";
      };
    };

    snippets.luasnip.enable = true;
    autopairs.nvim-autopairs.enable = true;

    git.gitsigns = {
      enable = true;
      mappings = {
        stageHunk = "<leader>gs";
        resetHunk = "<leader>gr";
        undoStageHunk = "<leader>gu";
        stageBuffer = "<leader>gS";
        resetBuffer = "<leader>gR";
        previewHunk = "<leader>gp";
        blameLine = "<leader>gb";
        diffThis = "<leader>gd";
        diffProject = "<leader>gD";
      };
    };

    treesitter = {
      enable = true;
      fold = true;
      indent.enable = false; # Keep filetype indentation; no automatic reindent.
      textobjects.enable = true;
      context = {
        enable = true;
        setupOpts = {
          max_lines = 3;
          min_window_height = 20;
          separator = null;
        };
      };
    };

    telescope = {
      enable = true;
      mappings = {
        findFiles = "<leader>fF";
        liveGrep = "<leader>fG";
        buffers = "<leader>fb";
        gitStatus = "<leader>fm";
        helpTags = "<leader>fh";
        resume = "<leader>fr";
        lspDocumentSymbols = "<leader>fs";
        lspWorkspaceSymbols = "<leader>fw";
        diagnostics = "<leader>fd";
      };
      setupOpts = {
        pickers.buffers = {
          sort_mru = true;
          sort_lastused = true;
          mappings = {
            i."<C-d>" = mkLuaInline "require('telescope.actions').delete_buffer";
            n."d" = mkLuaInline "require('telescope.actions').delete_buffer";
          };
        };
        defaults = {
          path_display = ["smart"];
          sorting_strategy = "ascending";
          buffer_previewer_maker = mkLuaInline ''
            function(filepath, bufnr, opts)
              local ext = filepath:match("%.([^%.]+)$")
              local images = {'png', 'jpg', 'jpeg', 'gif', 'webp', 'svg', 'bmp', 'heic', 'avif'}
              if not (ext and vim.tbl_contains(images, ext:lower()) and opts.winid and vim.api.nvim_win_is_valid(opts.winid)) then
                return require('telescope.previewers').buffer_previewer_maker(filepath, bufnr, opts)
              end

              local term = vim.api.nvim_open_term(bufnr, {})
              vim.fn.jobstart({
                '${lib.getExe pkgs.chafa}', '--format=symbols', '--colors=256',
                '--size=' .. vim.api.nvim_win_get_width(opts.winid) .. 'x' .. vim.api.nvim_win_get_height(opts.winid),
                filepath,
              }, {
                stdout_buffered = true,
                on_stdout = function(_, data)
                  if vim.api.nvim_buf_is_valid(bufnr) and vim.bo[bufnr].channel == term then
                    vim.api.nvim_chan_send(term, table.concat(data, '\r\n'))
                  end
                end,
              })
            end
          '';
          layout_config = {
            width = 0.9;
            height = 0.85;
            horizontal.preview_width = 0.6;
            horizontal.prompt_position = "top";
          };
        };
      };
      extensions = [
        {
          name = "fzf";
          packages = [pkgs.vimPlugins.telescope-fzf-native-nvim];
          setup.fzf = {
            fuzzy = true;
            override_generic_sorter = true;
            override_file_sorter = true;
            case_mode = "smart_case";
          };
        }
      ];
    };

    theme = {
      enable = true;
      name = "catppuccin";
      style = "mocha";
      transparent = false;
    };

    statusline.lualine.enable = true;
    tabline.nvimBufferline = {
      enable = true;
      setupOpts.options.numbers = "none";
      mappings = {
        cycleNext = "<S-l>";
        cyclePrevious = "<S-h>";
        pick = "<leader>bp";
        closeCurrent = null;
        moveNext = null;
        movePrevious = null;
        sortByDirectory = null;
        sortByExtension = null;
        sortById = null;
      };
    };
    visuals.fidget-nvim.enable = true;
    visuals.nvim-web-devicons.enable = true;

    binds.whichKey = {
      enable = true;
      register = {
        "<leader>f" = "Find";
        "<leader>g" = "Git";
        "<leader>c" = "Code";
        "<leader>b" = "Buffer";
        "<leader>t" = "Terminal / toggles";
        "<leader>s" = "Search / replace";
        "<leader>q" = "Session";
        "<leader>d" = "Debug";
        "<leader>dg" = "Step";
        "<leader>dv" = "Stack";
      };
    };

    luaConfigPost = ''
      local Snacks = require('snacks')
      Snacks.toggle.inlay_hints():map('<leader>th')
      Snacks.toggle.diagnostics():map('<leader>td')
      Snacks.toggle.option('wrap', { name = 'Wrap' }):map('<leader>tw')
      Snacks.toggle.option('spell', { name = 'Spelling' }):map('<leader>ts')
      Snacks.toggle.option('relativenumber', { name = 'Relative number' }):map('<leader>tn')
      local virtual_text = vim.diagnostic.config().virtual_text
      Snacks.toggle.new({
        id = 'diagnostic_lines',
        name = 'Full diagnostics under cursor line',
        get = function() return vim.diagnostic.config().virtual_lines and true or false end,
        set = function(state)
          vim.diagnostic.config({
            virtual_lines = state and { current_line = true } or false,
            virtual_text = not state and virtual_text,
          })
        end,
      }):map('<leader>tl')
      Snacks.toggle.new({
        id = 'smartcolumn',
        name = 'Line-length guide',
        get = function()
          local ok, autocmds = pcall(vim.api.nvim_get_autocmds, { group = 'SmartColumn' })
          return ok and #autocmds > 0
        end,
        set = function(state)
          if state then
            require('lz.n').trigger_load('smartcolumn-nvim')
            require('smartcolumn').setup()
            vim.api.nvim_exec_autocmds('BufEnter', { group = 'SmartColumn' })
          else
            vim.api.nvim_clear_autocmds({ group = 'SmartColumn' })
            for _, buf in ipairs(vim.api.nvim_list_bufs()) do vim.b[buf].prev_state = nil end
            for _, win in ipairs(vim.api.nvim_list_wins()) do vim.wo[win].colorcolumn = ''' end
          end
        end,
      }):map('<leader>tc')
    '';

    keymaps =
      (mkKeymaps "n" {
        "<leader>ff" = ["<cmd>lua require('fff').find_files()<CR>" "Find files (fff)"];
        "<leader>fg" = ["<cmd>lua require('fff').live_grep()<CR>" "Live grep (fff)"];
        "<leader>fo" = ["<cmd>Telescope oldfiles<CR>" "Recent files"];
        "<leader>fc" = ["<cmd>lua require('fff').live_grep_under_cursor()<CR>" "Search word under cursor"];
        "<leader>f/" = ["<cmd>Telescope current_buffer_fuzzy_find<CR>" "Search current buffer"];

        "<leader>e" = ["<cmd>lua require('oil').toggle_float()<CR>" "Toggle file explorer"];
        "-" = ["<cmd>Oil<CR>" "Open parent directory"];

        "<C-h>" = ["<C-w>h" "Move to left window"];
        "<C-j>" = ["<C-w>j" "Move to bottom window"];
        "<C-k>" = ["<C-w>k" "Move to top window"];
        "<C-l>" = ["<C-w>l" "Move to right window"];

        "<leader>bb" = ["<cmd>e #<CR>" "Switch to last file"];
        "<leader>bd" = ["<cmd>lua require('snacks').bufdelete()<CR>" "Delete buffer without closing splits"];
        "<leader>u" = ["<cmd>UndotreeToggle<CR>" "Browse undo history"];
        "<C-d>" = ["<C-d>zz" "Scroll down and center"];
        "<C-u>" = ["<C-u>zz" "Scroll up and center"];
        "n" = ["nzzzv" "Next match and center"];
        "N" = ["Nzzzv" "Previous match and center"];
        "]d" = ["<cmd>lua vim.diagnostic.jump({count = 1, float = true})<CR>" "Next diagnostic"];
        "[d" = ["<cmd>lua vim.diagnostic.jump({count = -1, float = true})<CR>" "Previous diagnostic"];
        "]q" = ["<cmd>cnext<CR>zz" "Next quickfix item"];
        "[q" = ["<cmd>cprevious<CR>zz" "Previous quickfix item"];
        "<leader>cd" = ["<cmd>lua vim.diagnostic.open_float()<CR>" "Line diagnostics"];
        "<leader>cq" = ["<cmd>lua vim.diagnostic.setqflist()<CR>" "Diagnostics in quickfix"];
        "<leader>cf" = ["<cmd>lua require('conform').format({async = true, lsp_format = 'fallback'})<CR>" "Format buffer (manual)"];
        "<leader>cs" = ["<cmd>lua vim.lsp.buf.signature_help()<CR>" "Signature help"];
        "gD" = ["<cmd>lua vim.lsp.buf.declaration()<CR>" "Go to declaration"];
        "gI" = ["<cmd>Telescope lsp_implementations<CR>" "Go to implementation"];
        "gy" = ["<cmd>Telescope lsp_type_definitions<CR>" "Go to type definition"];

        "<Esc>" = ["<cmd>nohlsearch<CR>" "Clear search highlight"];
        "J" = ["mzJ`z" "Join lines and keep cursor"];
        "Q" = ["<nop>" "Disable Ex mode"];
        "<leader>sw" = [":%s/\\<<C-r><C-w>\\>/<C-r><C-w>/gI<Left><Left><Left>" "Substitute word in file"];
        "<leader>sr" = ["<cmd>GrugFar<CR>" "Search and replace in project"];
        "]]" = {
          action = "function() require('snacks').words.jump(vim.v.count1) end";
          lua = true;
          desc = "Next reference of word";
        };
        "[[" = {
          action = "function() require('snacks').words.jump(-vim.v.count1) end";
          lua = true;
          desc = "Previous reference of word";
        };

        "<leader>gg" = ["<cmd>lua require('snacks').lazygit()<CR>" "Open LazyGit in floating terminal"];
        "<leader>gv" = ["<cmd>DiffviewOpen<CR>" "Review all changes (Diffview)"];
        "<leader>gh" = ["<cmd>DiffviewFileHistory %<CR>" "File history (Diffview)"];
        "<leader>tt" = ["<cmd>lua require('snacks').terminal()<CR>" "Toggle fish terminal"];
        "<leader>t+" = {
          action = resizeTerminal 5;
          lua = true;
          desc = "Increase terminal height";
        };
        "<leader>t-" = {
          action = resizeTerminal (-5);
          lua = true;
          desc = "Decrease terminal height";
        };
        "<leader>tx" = {
          action = "function() local t = require('snacks').terminal.get(nil, {create = false}); if t then t:hide() end end";
          lua = true;
          desc = "Hide fish terminal";
        };
        "<leader>tk" = {
          action = "function() local t = require('snacks').terminal.get(nil, {create = false}); if t then t:close() end end";
          lua = true;
          desc = "Close fish terminal";
        };

        "gd" = ["<cmd>Telescope lsp_definitions<CR>" "Go to definition"];
        # Neovim's native gr* prefix stays intact (grn, gra, gri, grt); a bare gr would wait timeoutlen.
        "grr" = ["<cmd>Telescope lsp_references<CR>" "Show references"];
        "K" = ["<cmd>lua vim.lsp.buf.hover()<CR>" "Show hover"];
        "<leader>rn" = ["<cmd>lua vim.lsp.buf.rename()<CR>" "Rename symbol"];
        "<leader>ca" = ["<cmd>lua vim.lsp.buf.code_action()<CR>" "Code action"];
      })
      ++ (mkKeymaps "x" {
        "J" = [":m '>+1<CR>gv=gv" "Move selection down"];
        "K" = [":m '<-2<CR>gv=gv" "Move selection up"];
        "<leader>p" = [''"_dP'' "Paste without replacing yank register"];
        "<leader>fc" = ["<cmd>lua require('fff').live_grep_under_cursor()<CR>" "Search selection"];
        "<" = ["<gv" "Indent left"];
        ">" = [">gv" "Indent right"];
        "<leader>sr" = [":GrugFar<CR>" "Search and replace selection in project"];
      })
      ++ (mkKeymaps ["n" "x" "o"] {
        "]f" = {
          action = "function() require('nvim-treesitter-textobjects.move').goto_next_start('@function.outer', 'textobjects') end";
          lua = true;
          desc = "Next function";
        };
        "[f" = {
          action = "function() require('nvim-treesitter-textobjects.move').goto_previous_start('@function.outer', 'textobjects') end";
          lua = true;
          desc = "Previous function";
        };
      });

    ui.smartcolumn = {
      enable = true;
      setupOpts.colorcolumn = "80";
    };

    ui.borders = {
      enable = true;
      globalStyle = "rounded";
    };

    languages = {
      enableTreesitter = true;
      enableFormat = true;
      enableExtraDiagnostics = true;
      enableDAP = true;

      nix = {
        enable = true;
        lsp.servers = ["nixd"];
      };

      rust = {
        enable = true;
        extensions.crates-nvim.enable = true;
        # Disabled by default when Rust LSP is enabled.
        format.enable = true;
      };

      lua = {
        enable = true;
        extensions.lazydev.enable = true;
      };

      bash.enable = true;
      # TypeScript 7's native (Go) language server.
      typescript = {
        enable = true;
        lsp.servers = ["typescript-go"];
      };

      tsx = {
        enable = true;
        lsp.servers = ["typescript-go"];
        extraDiagnostics.enable = false; # nvf only offers Biome, which runs without a project config.
      };

      markdown = {
        enable = true;
        lsp.enable = false;
        format.type = ["rumdl"];
        extraDiagnostics.types = ["rumdl"];
      };

      python = {
        enable = true;
        extraDiagnostics.enable = false; # Project-specific type checkers belong in dev shells.
      };

      go = {
        enable = true;
        extraDiagnostics.enable = false; # Project-specific linters belong in dev shells.
      };

      json = {
        enable = true;
        format.type = ["prettier"];
      };

      yaml.enable = true;

      toml = {
        enable = true;
        extraDiagnostics.enable = false; # Taplo's LSP already reports diagnostics.
      };

      fish.enable = true;
      nu.enable = true;
    };
  };
}
