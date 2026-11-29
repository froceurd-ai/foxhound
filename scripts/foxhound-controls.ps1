function Get-FoxhoundControls {
    param([string]$Path, [switch]$Configure)

    $actions = @(
        'Pause (Menu)', 'Carte / Vue', 'Valider / Interagir (A)', 'Retour (B)',
        'Action X', 'Action Y', 'Croix haut', 'Croix bas', 'Croix gauche', 'Croix droite',
        'Gâchette haute gauche (LB)', 'Gâchette haute droite (RB)', 'Appui stick gauche', 'Appui stick droit',
        'Gâchette gauche (LT)', 'Gâchette droite (RT)', 'Déplacer à gauche', 'Déplacer à droite',
        'Avancer', 'Reculer', 'Regarder à droite', 'Regarder à gauche', 'Regarder en haut', 'Regarder en bas'
    )
    $defaults = @(27, 9, 13, 8, 88, 89, 38, 40, 37, 39, 81, 69, 70, 72, 90, 67, 65, 68, 87, 83, 76, 74, 73, 75)
    $choices = [ordered]@{
        'Aucune' = 0; 'Entrée' = 13; 'Échap' = 27; 'Retour arrière' = 8; 'Tabulation' = 9
        'Clic gauche' = 1; 'Clic droit' = 2; 'Clic molette' = 4; 'Souris 4' = 5; 'Souris 5' = 6
        'Espace' = 32; 'Flèche haut' = 38; 'Flèche bas' = 40; 'Flèche gauche' = 37; 'Flèche droite' = 39
        'Maj gauche' = 160; 'Maj droite' = 161; 'Ctrl gauche' = 162; 'Ctrl droit' = 163
        'Alt gauche' = 164; 'Alt droit' = 165; 'Inser' = 45; 'Suppr' = 46
    }
    foreach ($code in (65..90)) { $choices[[string][char]$code] = $code }
    foreach ($digit in (0..9)) {
        $choices["$digit"] = 48 + $digit
        $choices["Pavé $digit"] = 96 + $digit
    }
    foreach ($number in (1..12 | Where-Object { $_ -ne 8 })) { $choices["F$number"] = 111 + $number }
    $names = @{}
    foreach ($choice in $choices.GetEnumerator()) { $names[[int]$choice.Value] = $choice.Key }

    $profile = $null
    if (Test-Path -LiteralPath $Path) {
        try {
            $profile = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -ErrorAction Stop
            if ($profile.keys.Count -ne $actions.Count -or
                @($profile.keys | Where-Object { !$names.ContainsKey([int]$_) }).Count -or
                !($profile.mouseLook -is [bool]) -or
                ![double]::IsFinite([double]$profile.sensitivity) -or
                [double]$profile.sensitivity -lt 0.25 -or [double]$profile.sensitivity -gt 4) {
                throw 'Format du profil invalide.'
            }
        } catch {
            Write-Warning 'Le profil de commandes est illisible. Les touches par défaut sont disponibles.'
            $profile = $null
        }
    }
    if (!$profile) { $profile = [pscustomobject]@{keys = $defaults; mouseLook = $true; sensitivity = 1.0} }

    if ($Configure) {
        Add-Type -AssemblyName System.Windows.Forms
        Add-Type -AssemblyName System.Drawing
        [Windows.Forms.Application]::EnableVisualStyles()
        $form = [Windows.Forms.Form]::new()
        $form.Text = 'Foxhound — Commandes'
        $form.ClientSize = [Drawing.Size]::new(650, 668)
        $form.MinimumSize = [Drawing.Size]::new(560, 570)
        $form.StartPosition = 'CenterScreen'
        $form.Font = [Drawing.Font]::new('Segoe UI', 10)

        $header = [Windows.Forms.Label]::new()
        $header.Text = 'Associe chaque commande Xbox à une touche ou à un bouton de souris.'
        $header.Dock = 'Top'
        $header.Height = 36
        $header.Padding = [Windows.Forms.Padding]::new(12, 8, 0, 0)

        $grid = [Windows.Forms.DataGridView]::new()
        $grid.Dock = 'Fill'
        $grid.AllowUserToAddRows = $false
        $grid.AllowUserToDeleteRows = $false
        $grid.RowHeadersVisible = $false
        $grid.AutoSizeColumnsMode = 'Fill'
        $grid.EditMode = 'EditOnEnter'
        $actionColumn = [Windows.Forms.DataGridViewTextBoxColumn]::new()
        $actionColumn.HeaderText = 'Action en jeu'
        $actionColumn.ReadOnly = $true
        $actionColumn.FillWeight = 62
        $actionColumn.SortMode = 'NotSortable'
        $keyColumn = [Windows.Forms.DataGridViewComboBoxColumn]::new()
        $keyColumn.HeaderText = 'Touche'
        $keyColumn.FillWeight = 38
        $keyColumn.SortMode = 'NotSortable'
        $keyColumn.Items.AddRange([object[]]@($choices.Keys))
        [void]$grid.Columns.Add($actionColumn)
        [void]$grid.Columns.Add($keyColumn)
        for ($i = 0; $i -lt $actions.Count; $i++) {
            [void]$grid.Rows.Add($actions[$i], $names[[int]$profile.keys[$i]])
        }

        $footer = [Windows.Forms.FlowLayoutPanel]::new()
        $footer.FlowDirection = 'TopDown'
        $footer.WrapContents = $false
        $footer.Dock = 'Bottom'
        $footer.Height = 132
        $footer.Padding = [Windows.Forms.Padding]::new(10, 4, 0, 0)
        $options = [Windows.Forms.FlowLayoutPanel]::new()
        $options.AutoSize = $true
        $options.WrapContents = $false
        $mouse = [Windows.Forms.CheckBox]::new()
        $mouse.Text = 'Caméra à la souris'
        $mouse.AutoSize = $true
        $mouse.Checked = $profile.mouseLook
        $sensitivityLabel = [Windows.Forms.Label]::new()
        $sensitivityLabel.Text = 'Sensibilité'
        $sensitivityLabel.AutoSize = $true
        $sensitivity = [Windows.Forms.NumericUpDown]::new()
        $sensitivity.Minimum = 0.25
        $sensitivity.Maximum = 4
        $sensitivity.DecimalPlaces = 2
        $sensitivity.Increment = 0.05
        $sensitivity.Value = [decimal]$profile.sensitivity
        $sensitivity.Width = 65
        $options.Controls.AddRange(@($mouse, $sensitivityLabel, $sensitivity))
        $hint = [Windows.Forms.Label]::new()
        $hint.Text = "F8 bascule la capture. Échap la libère.`nLe clic gauche capture aussi la souris quand il est libre."
        $hint.AutoSize = $true

        $buttons = [Windows.Forms.FlowLayoutPanel]::new()
        $buttons.AutoSize = $true
        $launch = [Windows.Forms.Button]::new()
        $launch.Text = 'Lancer'
        $launch.AutoSize = $true
        $cancel = [Windows.Forms.Button]::new()
        $cancel.Text = 'Annuler'
        $cancel.AutoSize = $true
        $cancel.DialogResult = 'Cancel'
        $reset = [Windows.Forms.Button]::new()
        $reset.Text = 'Réinitialiser'
        $reset.AutoSize = $true
        $reset.Add_Click({
            [void]$grid.EndEdit()
            for ($i = 0; $i -lt $actions.Count; $i++) {
                $grid.Rows[$i].Cells[1].Value = $names[[int]$defaults[$i]]
            }
            $mouse.Checked = $true
            $sensitivity.Value = 1
        })
        $launch.Add_Click({
            [void]$grid.EndEdit()
            $keys = @($grid.Rows | ForEach-Object { [int]$choices[$_.Cells[1].Value] })
            $duplicate = $keys | Where-Object { $_ -ne 0 } | Group-Object | Where-Object Count -gt 1 | Select-Object -First 1
            if ($duplicate) {
                [void][Windows.Forms.MessageBox]::Show($form, "La touche $($names[[int]$duplicate.Name]) est assignée à plusieurs actions.", 'Commandes', 'OK', 'Warning')
                return
            }
            $form.DialogResult = 'OK'
        })
        $buttons.Controls.AddRange(@($launch, $cancel, $reset))
        $footer.Controls.AddRange(@($options, $hint, $buttons))
        $form.Controls.AddRange(@($grid, $footer, $header))
        $form.CancelButton = $cancel
        try {
            if ($form.ShowDialog() -ne [Windows.Forms.DialogResult]::OK) { return $null }
            $profile = [pscustomobject]@{
                keys = @($grid.Rows | ForEach-Object { [int]$choices[$_.Cells[1].Value] })
                mouseLook = $mouse.Checked
                sensitivity = [double]$sensitivity.Value
            }
            $folder = Split-Path -Parent $Path
            [void][IO.Directory]::CreateDirectory($folder)
            $tmp = Join-Path $folder ([Guid]::NewGuid().ToString() + '.tmp')
            try {
                [IO.File]::WriteAllText($tmp, ($profile | ConvertTo-Json))
                [IO.File]::Move($tmp, $Path, $true)
            } finally {
                if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) }
            }
        } finally { $form.Dispose() }
    }
    @{
        VICTORY_PAD_BINDINGS = $profile.keys -join ','
        VICTORY_MOUSE_LOOK = if ($profile.mouseLook) { '1' } else { '0' }
        VICTORY_MOUSE_SENSITIVITY = ([double]$profile.sensitivity).ToString([Globalization.CultureInfo]::InvariantCulture)
    }
}
