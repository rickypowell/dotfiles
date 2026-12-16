return {
  {
    "neovim/nvim-lspconfig",

    dependencies = {
      "williamboman/mason.nvim",
      "williamboman/mason-lspconfig.nvim",
      { "folke/neodev.nvim", opts = {} },
      "hrsh7th/cmp-nvim-lsp",
      "hrsh7th/cmp-buffer",
      "hrsh7th/cmp-path",
      "hrsh7th/cmp-cmdline",
      "hrsh7th/nvim-cmp",

      -- vsnip user
      -- "hrsh7th/cmp-vsnip",
      -- "hrsh7th/vim-vsnip",
      -- luasnip users.
      "L3MON4D3/LuaSnip",
      "saadparwaiz1/cmp_luasnip",

      -- LSP status
      {
        "j-hui/fidget.nvim",
        opts = {},
      },

      -- custom completion formattings
      -- "onsails/lspkind.nvim",
    },

    config = function()
      local function project_python(root_dir)
        -- root_dir can be nil when opening a standalone file with no project markers
        if type(root_dir) ~= "string" or root_dir == "" or vim.fn.isdirectory(root_dir) == 0 then
          root_dir = vim.uv.cwd()
        end

        if root_dir then
          local local_python = root_dir .. "/.venv/bin/python"
          if vim.fn.executable(local_python) == 1 then
            return local_python
          end

          if vim.fn.executable("poetry") == 1 then
            local ok, result = pcall(function()
              return vim.system(
                { "poetry", "env", "info", "--executable" },
                { cwd = root_dir, text = true }
              ):wait()
            end)

            if ok and result.code == 0 and result.stdout then
              local poetry_python = vim.trim(result.stdout)
              if vim.fn.executable(poetry_python) == 1 then
                return poetry_python
              end
            end
          end
        end

        return vim.fn.exepath("python3")
      end

      vim.lsp.config("pyright", {
        before_init = function(params, config)
          local root_dir = config.root_dir
            or (params and params.rootPath)
            or (params and params.rootUri and vim.uri_to_fname(params.rootUri))

          config.settings = config.settings or {}
          config.settings.python = config.settings.python or {}
          config.settings.python.pythonPath = project_python(root_dir)
        end,
      })

      require("mason").setup({
        ui = {
          border = "rounded",
        },
      })
      require("mason-lspconfig").setup({
        automatic_installation = false,
        ensure_installed = {
          "terraformls",
          "ruff",
          "pyright",
          "lua_ls",
          "rust_analyzer",
          "ts_ls",
          "eslint",
          -- "gopls",
          "html",
          "cssls",
          "jsonls",
          "bashls",
          "clangd",
          "jdtls",
          -- "remark_ls",
          "marksman",
          "mdx_analyzer",
          "terraformls",
          "vimls",
          "yamlls",
          "zls",
          "regols",
        },
        handlers = {
          function(server_name)
            local capabilities = vim.lsp.protocol.make_client_capabilities()
            capabilities.textDocument.completion.completionItem.snippetSupport = true

            vim.lsp.config(server_name, {
              capabilities = capabilities,
            })
            vim.lsp.enable(server_name)
          end,

          ["rust_analyzer"] = function(server_name)
            local capabilities = vim.lsp.protocol.make_client_capabilities()
            capabilities.textDocument.completion.completionItem.snippetSupport = true

            vim.lsp.config(server_name, {
              capabilities = capabilities,
              settings = {
                ["rust-analyzer"] = {
                  inlayHints = {
                    typeHints = {
                      enable = true,
                    },
                    parameterHints = {
                      enable = true,
                    },
                    chainingHints = {
                      enable = false,
                    },
                  },
                },
              },
            })
            vim.lsp.enable(server_name)
          end,

          ["eslint"] = function(server_name)
            local capabilities = vim.lsp.protocol.make_client_capabilities()
            capabilities.textDocument.completion.completionItem.snippetSupport = true

            vim.lsp.config(server_name, {
              capabilities = capabilities,
            })
            vim.lsp.enable(server_name)
          end,

          ["ts_ls"] = function(server_name)
            local capabilities = vim.lsp.protocol.make_client_capabilities()
            capabilities.textDocument.completion.completionItem.snippetSupport = true

            vim.lsp.config(server_name, {
              capabilities = capabilities,
              root_dir = function(bufnr, on_dir)
                on_dir(vim.fs.root(bufnr, { "tsconfig.json", "jsconfig.json", "package.json", ".git" }))
              end,
              settings = {
                typescript = {
                  inlayHints = {
                    includeInlayParameterNameHints = "all",
                    includeInlayParameterNameHintsWhenArgumentMatchesName = false,
                    includeInlayFunctionParameterTypeHints = true,
                    includeVariableTypeHints = true,
                    includeInlayPropertyDeclarationTypeHints = true,
                    includeInlayFunctionLikeReturnTypeHints = true,
                    includeInlayEnumMemberValueHints = true,
                  },
                },
              },
            })
            vim.lsp.enable(server_name)
          end,

          ["zls"] = function(server_name)
            local capabilities = vim.lsp.protocol.make_client_capabilities()
            capabilities.textDocument.completion.completionItem.snippetSupport = true

            vim.lsp.config(server_name, {
              capabilities = capabilities,
              settings = {
                zls = {
                  enable_build_on_save = true,
                  semantic_tokens = "full",
                  warn_style = true,
                  enable_inlay_hints = true,
                  inlay_hints_show_builtin = true,
                  inlay_hints_exclude_single_argument = true,
                  inlay_hints_hide_redundant_param_names = false,
                  inlay_hints_hide_redundant_param_names_last_token = false,
                },
              },
            })
            vim.lsp.enable(server_name)
          end,

          ["lua_ls"] = function()
            vim.lsp.config("lua_ls", {
              settings = {
                Lua = {
                  diagnostics = {
                    -- Get the lsp to recognize the `vim` global
                    globals = { "vim" },
                  },
                },
              },
            })
            vim.lsp.enable("lua_ls")
          end,
        },
      })

      -- inlay hints
      vim.lsp.inlay_hint.enable(true)

      -- swift lsp
      local sourcekit_cmd
      local function resolve_sourcekit_cmd()
        if sourcekit_cmd then
          return sourcekit_cmd
        end

        if vim.fn.executable("xcrun") == 1 then
          local ok, result = pcall(function()
            return vim.system({ "xcrun", "-f", "sourcekit-lsp" }, { text = true }):wait()
          end)
          if ok and result.code == 0 and result.stdout then
            local resolved = vim.trim(result.stdout)
            if resolved ~= "" and vim.fn.executable(resolved) == 1 then
              sourcekit_cmd = { resolved }
              return sourcekit_cmd
            end
          end
        end

        sourcekit_cmd = { "sourcekit-lsp" }
        return sourcekit_cmd
      end

      local function canonical_path(path)
        if not path or path == "" then
          return nil
        end
        local abs = vim.fs.normalize(vim.fs.abspath(path))
        local real = vim.uv.fs_realpath(abs)
        if real then
          return vim.fs.normalize(real)
        end
        for ancestor in vim.fs.parents(abs) do
          local real_ancestor = vim.uv.fs_realpath(ancestor)
          if real_ancestor then
            local rel = vim.fs.relpath(ancestor, abs)
            if rel then
              return vim.fs.joinpath(vim.fs.normalize(real_ancestor), rel)
            end
            break
          end
        end
        return abs
      end

      local function is_build_server_marker(name, path)
        if name == "buildServer.json" or name == ".bsp" then
          return true
        end
        if name == ".nvim" then
          return vim.uv.fs_stat(vim.fs.joinpath(path, ".nvim", "xcodebuild")) ~= nil
        end
        return false
      end

      local function is_xcworkspace(name, path)
        return name:match("%.xcworkspace$") ~= nil
          and not path:match("%.xcodeproj$")
          and not path:match("%.xcodeproj/")
      end

      local function is_xcodeproj(name, _path)
        return name:match("%.xcodeproj$") ~= nil
      end

      local function has_build_server_marker(dir)
        return vim.uv.fs_stat(vim.fs.joinpath(dir, "buildServer.json")) ~= nil
          or vim.uv.fs_stat(vim.fs.joinpath(dir, ".bsp")) ~= nil
          or vim.uv.fs_stat(vim.fs.joinpath(dir, ".nvim", "xcodebuild")) ~= nil
      end

      local function has_xcworkspace(dir)
        local handle = vim.uv.fs_scandir(dir)
        if not handle then
          return false
        end
        while true do
          local name = vim.uv.fs_scandir_next(handle)
          if not name then
            break
          end
          if is_xcworkspace(name, dir) then
            return true
          end
        end
        return false
      end

      local function find_root_upward(start_path, marker, git_root)
        if not start_path then
          return nil
        end
        if git_root and vim.fs.relpath(git_root, start_path) == nil then
          return nil
        end
        local stop = git_root and git_root ~= "/" and vim.fs.dirname(git_root) or nil
        local matches = vim.fs.find(marker, {
          upward = true,
          path = start_path,
          stop = stop,
        })
        if #matches > 0 then
          return vim.fs.dirname(matches[1])
        end
        return nil
      end

      -- Enumerate 1-level subdirectories of git_root for sibling workspace layouts
      -- (e.g., Repo/iOS/App.xcworkspace + Repo/Packages/PkgA/Package.swift).
      local function get_git_sibling_dirs(git_root)
        local handle = vim.uv.fs_scandir(git_root)
        if not handle then
          return {}
        end

        local subdirs = {}
        while true do
          local name, etype = vim.uv.fs_scandir_next(handle)
          if not name then
            break
          end

          if
            name:sub(1, 1) ~= "."
            and not name:match("%.xcworkspace$")
            and not name:match("%.xcodeproj$")
          then
            local subdir = vim.fs.joinpath(git_root, name)
            local is_dir = etype == "directory"
            if not is_dir and (etype == nil or etype == "link") then
              local stat = vim.uv.fs_stat(subdir)
              is_dir = stat ~= nil and stat.type == "directory"
            end

            if is_dir then
              subdirs[#subdirs + 1] = subdir
            end
          end
        end

        table.sort(subdirs)
        return subdirs
      end

      local function sourcekit_root_dir(bufnr)
        if vim.bo[bufnr].buftype ~= "" then
          return nil
        end

        local raw_fname = vim.api.nvim_buf_get_name(bufnr)
        if raw_fname == "" or raw_fname:match("^%a[%w+.-]*://") then
          return nil
        end

        local fname = canonical_path(raw_fname)
        if not fname then
          return nil
        end

        local fname_git_root = vim.fs.root(fname, ".git")
        local cwd = canonical_path(vim.uv.cwd())
        local related_cwd
        if cwd then
          local in_cwd = vim.fs.relpath(cwd, fname) ~= nil
          local same_git_root = fname_git_root ~= nil and fname_git_root == vim.fs.root(cwd, ".git")
          if
            (in_cwd or same_git_root)
            and (not fname_git_root or vim.fs.relpath(fname_git_root, cwd) ~= nil)
          then
            related_cwd = cwd
          end
        end

        local sibling_dirs
        local function find_in_siblings(dir_predicate)
          if not fname_git_root then
            return nil
          end
          if not sibling_dirs then
            sibling_dirs = get_git_sibling_dirs(fname_git_root)
          end
          for _, subdir in ipairs(sibling_dirs) do
            if dir_predicate(subdir) then
              return subdir
            end
          end
          return nil
        end

        local build_server_root = find_root_upward(fname, is_build_server_marker, fname_git_root)
          or find_root_upward(related_cwd, is_build_server_marker, fname_git_root)
          or find_in_siblings(has_build_server_marker)
        if build_server_root then
          return build_server_root
        end

        local workspace_root = find_root_upward(fname, is_xcworkspace, fname_git_root)
          or find_root_upward(related_cwd, is_xcworkspace, fname_git_root)
          or find_in_siblings(has_xcworkspace)
        if workspace_root then
          return workspace_root
        end

        local project_root = find_root_upward(fname, is_xcodeproj, fname_git_root)
          or find_root_upward(related_cwd, is_xcodeproj, fname_git_root)
        if project_root then
          return project_root
        end

        return find_root_upward(fname, { "compile_commands.json", "Package.swift" }, fname_git_root)
          or fname_git_root
      end

      local capabilities = vim.lsp.protocol.make_client_capabilities()
      capabilities.textDocument.completion.completionItem.snippetSupport = true
      capabilities.workspace.didChangeWatchedFiles.dynamicRegistration = true
      capabilities.textDocument.diagnostic = vim.tbl_deep_extend(
        "force",
        capabilities.textDocument.diagnostic or {},
        {
          dynamicRegistration = true,
          relatedDocumentSupport = true,
        }
      )

      vim.lsp.config("sourcekit", {
        cmd = function(dispatchers, config)
          return vim.lsp.rpc.start(resolve_sourcekit_cmd(), dispatchers, {
            cwd = config.cmd_cwd,
            env = config.cmd_env,
            detached = config.detached,
          })
        end,
        root_dir = function(bufnr, on_dir)
          local root = sourcekit_root_dir(bufnr)
          if root then
            on_dir(root)
          end
        end,
        capabilities = capabilities,
        flags = {
          debounce_text_changes = 1000, -- milliseconds
          timeout_ms = 30000,           -- increased from 20s for large iOS projects
        },
      })
      vim.lsp.enable("sourcekit")

      -- Global mappings.
      -- See `:help vim.diagnostic.*` for documentation on any of the below functions
      local function jump_to_diagnostic(navigate)
        navigate()
        vim.cmd("normal! zz")
      end

      vim.keymap.set("n", "[d", function()
        jump_to_diagnostic(vim.diagnostic.goto_prev)
      end, { desc = "Diagnostic previous" })
      vim.keymap.set("n", "]d", function()
        jump_to_diagnostic(vim.diagnostic.goto_next)
      end, { desc = "Diagnostic next" })

      -- float windows with borders
      local hover_opts = {
        border = "single",
      }
      vim.lsp.handlers["textDocument/hover"] = function(err, result, ctx, config)
        config = config or {}
        config.border = hover_opts.border
        return vim.lsp.handlers.hover(err, result, ctx, config)
      end

      local signature_opts = {
        border = "single",
      }
      vim.lsp.handlers["textDocument/signatureHelp"] = function(err, result, ctx, config)
        config = config or {}
        config.border = signature_opts.border
        return vim.lsp.handlers.signature_help(err, result, ctx, config)
      end

      -- completions
      local cmp = require("cmp")
      -- local lspkind = require("lspkind")

      cmp.setup({
        snippet = {
          -- REQUIRED - you must specify a snippet engine
          expand = function(args)
            -- vim.fn["vsnip#anonymous"](args.body) -- For `vsnip` users.
            require("luasnip").lsp_expand(args.body) -- For `luasnip` users.
            -- require("snippy").expand_snippet(args.body) -- For `snippy` users.
            -- vim.fn["UltiSnips#Anon"](args.body) -- For `ultisnips` users.
          end,
        },
        window = {
          completion = cmp.config.window.bordered(),
          documentation = cmp.config.window.bordered(),
        },
        mapping = cmp.mapping.preset.insert({
          ["<C-b>"] = cmp.mapping.scroll_docs(-4),
          ["<C-f>"] = cmp.mapping.scroll_docs(4),
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<C-e>"] = cmp.mapping.abort(),
          ["<CR>"] = cmp.mapping.confirm({ select = true }), -- Accept currently selected item. Set `select` to `false` to only confirm explicitly selected items.
        }),
        sources = cmp.config.sources({
          { name = "nvim_lsp" },
          -- { name = "vsnip" },   -- For vsnip users.
          { name = "luasnip" }, -- For luasnip users.
          { name = "treesitter" },
          -- { name = "ultisnips" }, -- For ultisnips users.
          -- { name = "snippy" }, -- For snippy users.
        }, {
          { name = "buffer" },
        }),
        formatting = {
          fields = { "abbr", "kind", "menu" },
          expandable_indicator = true,
          format = function(entry, vim_item)
            local kind_icons = {
              Text = "",
              Method = "󰆧",
              Function = "󰊕",
              Constructor = "",
              Field = "󰇽",
              Variable = "󰂡",
              Class = "󰠱",
              Interface = "",
              Module = "",
              Property = "󰜢",
              Unit = "",
              Value = "󰎠",
              Enum = "",
              Keyword = "󰌋",
              Snippet = "",
              Color = "󰏘",
              File = "󰈙",
              Reference = "",
              Folder = "󰉋",
              EnumMember = "",
              Constant = "󰏿",
              Struct = "",
              Event = "",
              Operator = "󰆕",
              TypeParameter = "󰅲",
            }

            -- Kind icons
            vim_item.kind = string.format('%s %s', kind_icons[vim_item.kind], vim_item.kind) -- This concatonates the icons with the name of the item kind
            -- Source
            vim_item.menu = ({
              buffer = "[Buffer]",
              -- nvim_lsp = "🍦",
              -- nvim_lsp = "[LSP]",
              nvim_lsp = "☁️ ",
              luasnip = "[LuaSnip]",
              nvim_lua = "[Lua]",
              latex_symbols = "[LaTeX]",
              treesitter = "🌲",
            })[entry.source.name]
            return vim_item
          end
        },
      })

      -- Diagnostics
      vim.diagnostic.config({
        update_on_insert = true,
        float = { border = "single" },
        focus = {
          focusable = false,
          style = "minimal",
          border = "rounded",
          source = "always",
          header = "",
          prefix = "",
        },
      })
    end,
  },
}
