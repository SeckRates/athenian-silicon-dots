-- Athenian Silicon — Yazi Status Bar Badges (ATHENIAN / ARCH)
-- pcall-guarded so Yazi never errors across minor API upgrades.
pcall(function()
    if Status and Status.children_add then
        Status:children_add(function()
            return ui.Line {
                ui.Span("  "),
                ui.Span(" ATHENIAN "):fg("#0D1014"):bg("#E8E6E1"):bold(),
                ui.Span(" "),
                ui.Span(" ARCH "):fg("#0D1014"):bg("#C8A464"):bold(),
            }
        end, 1500, Status.RIGHT)
    end
end)
