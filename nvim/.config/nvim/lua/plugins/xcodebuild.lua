-- run `:checkhealth xcodebuild` to troubleshoot specific features
return {
  'wojciech-kulik/xcodebuild.nvim',

  enabled = true,

  dependencies = {
    'folke/snacks.nvim',
    'MunifTanjim/nui.nvim',
    -- for further sourcekit-lsp support
    -- brew install xcode-build-server
    -- install ImageMagick for Preview support
    -- brew install imagemagick
  },

  config = function()
    require('xcodebuild').setup({
      project_config = {
        search_in_parent_dirs = true,
        reload_on_cwd_change = true,
      },
      commands = {
        extra_build_args = { "-parallelizeTargets" },
        extra_test_args = { "-parallelizeTargets" },
        project_search_max_depth = 5,
      },
      test_search = {
        file_matching = "filename_lsp",
        -- Disable SwiftFileList target matching so Swift Testing ("SwiftTesting" log target),
        -- "-testable" intermediate targets, and SPM sub-package tests aren't dropped.
        target_matching = false,
        lsp_client = "sourcekit",
        lsp_timeout = 1000,
      },
      project_manager = {
        -- Skip xcp .xcodeproj updates for files inside SwiftPM sub-packages, while allowing
        -- app target files even if the workspace root also has a tooling Package.swift.
        should_update_project = function(path)
          if type(path) ~= "string" or path == "" then
            return false
          end

          local normalized = vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))
          if vim.fs.basename(normalized) == "Package.swift" then
            return false
          end

          local dir = normalized
          while dir and dir ~= "" do
            local handle = vim.uv.fs_scandir(dir)
            if handle then
              local has_package_swift = false
              local has_xcode_container = false
              local has_git = false

              while true do
                local name = vim.uv.fs_scandir_next(handle)
                if not name then
                  break
                end
                if name == "Package.swift" then
                  has_package_swift = true
                elseif name:match("%.xcodeproj$") or name:match("%.xcworkspace$") then
                  has_xcode_container = true
                elseif name == ".git" then
                  has_git = true
                end
              end

              if has_xcode_container then
                return true
              end
              if has_package_swift then
                return false
              end
              if has_git then
                break
              end
            end

            local parent = vim.fs.dirname(dir)
            if not parent or parent == dir then
              break
            end
            dir = parent
          end

          return true
        end,
      },
      integrations = {
        xcode_build_server = {
          enabled = true,
          guess_scheme = false,
        },
        oil_nvim = {
          enabled = true,
        },
      },
    })

    -- vim.keymap.set("n", "<leader>X", "<cmd>XcodebuildPicker<cr>", { desc = "Show Xcodebuild Actions" })
    -- vim.keymap.set("n" "<leader>xf", "<cmd>XcodebuildProjectManager<cr>", { desc = "Show Project Manager Actions" })

    vim.keymap.set("n", "<leader>xb", "<cmd>XcodebuildBuild<cr>", { desc = "Build Project" })
    vim.keymap.set("n", "<leader>xB", "<cmd>XcodebuildBuildForTesting<cr>", { desc = "Build For Testing" })
    vim.keymap.set("n", "<leader>xr", "<cmd>XcodebuildBuildRun<cr>", { desc = "Build & Run Project" })

    vim.keymap.set("n", "<leader>xt", "<cmd>XcodebuildTest<cr>", { desc = "Run Tests" })
    vim.keymap.set("v", "<leader>xt", "<cmd>XcodebuildTestSelected<cr>", { desc = "Run Selected Tests" })
    vim.keymap.set("n", "<leader>xT", "<cmd>XcodebuildTestClass<cr>", { desc = "Run Current Test Class" })
    -- vim.keymap.set("n", "<leader>x.", "<cmd>XcodebuildTestRepeat<cr>", { desc = "Repeat Last Test Run" })

    vim.keymap.set("n", "<leader>xL", "<cmd>XcodebuildToggleLogs<cr>", { desc = "Toggle Xcodebuild Logs" })
    -- vim.keymap.set("n", "<leader>xc", "<cmd>XcodebuildToggleCodeCoverage<cr>", { desc = "Toggle Code Coverage" })
    -- vim.keymap.set("n", "<leader>xC", "<cmd>XcodebuildShowCodeCoverageReport<cr>", { desc = "Show Code Coverage Report" })
    -- vim.keymap.set("n", "<leader>xe", "<cmd>XcodebuildTestExplorerToggle<cr>", { desc = "Toggle Test Explorer" })
    -- vim.keymap.set("n", "<leader>xs", "<cmd>XcodebuildFailingSnapshots<cr>", { desc = "Show Failing Snapshots" })

    vim.keymap.set("n", "<leader>xp", "<cmd>XcodebuildPreviewGenerateAndShow<cr>", { desc = "Generate Preview" })
    vim.keymap.set("n", "<leader>xP", "<cmd>XcodebuildPreviewToggle<cr>", { desc = "Toggle Preview" })

    -- vim.keymap.set("n", "<leader>xd", "<cmd>XcodebuildSelectDevice<cr>", { desc = "Select Device" })
    -- vim.keymap.set("n", "<leader>xq", "<cmd>Telescope quickfix<cr>", { desc = "Show QuickFix List" })

    vim.keymap.set("n", "<leader>xX", "<cmd>XcodebuildQuickfixLine<cr>", { desc = "Quickfix Line" })
    vim.keymap.set("n", "<leader>xA", "<cmd>XcodebuildCodeActions<cr>", { desc = "Show Code Actions" })
  end,
}
