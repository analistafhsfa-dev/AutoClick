#requires -Version 5.1
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms

# API nativa do Windows para posicionar o cursor e executar cliques.
if (-not ([System.Management.Automation.PSTypeName]'AutoClickMouseAPI').Type) {
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

public static class AutoClickMouseAPI
{
    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SetCursorPos(int X, int Y);

    [DllImport("user32.dll")]
    public static extern void mouse_event(uint flags, uint dx, uint dy, uint data, UIntPtr extraInfo);

    [DllImport("user32.dll")]
    public static extern short GetAsyncKeyState(int vKey);

    public static void Click(bool rightButton)
    {
        uint down = rightButton ? (uint)0x0008 : (uint)0x0002;
        uint up   = rightButton ? (uint)0x0010 : (uint)0x0004;

        mouse_event(down, 0, 0, 0, UIntPtr.Zero);
        mouse_event(up,   0, 0, 0, UIntPtr.Zero);
    }
}
"@
}

[xml]$Xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="AutoClick - Duas posições"
        Width="470" Height="590"
        MinWidth="470" MinHeight="590"
        ResizeMode="CanMinimize"
        WindowStartupLocation="CenterScreen"
        Background="#F1F4F8"
        FontFamily="Segoe UI">
    <Window.Resources>
        <Style TargetType="{x:Type Button}">
            <Setter Property="Height" Value="36"/>
            <Setter Property="Margin" Value="4"/>
            <Setter Property="Padding" Value="8,4"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
        </Style>
        <Style TargetType="{x:Type TextBox}">
            <Setter Property="Height" Value="29"/>
            <Setter Property="Padding" Value="5,3"/>
            <Setter Property="VerticalContentAlignment" Value="Center"/>
        </Style>
    </Window.Resources>

    <Grid Margin="18">
        <Grid.RowDefinitions>
            <RowDefinition Height="58"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="58"/>
        </Grid.RowDefinitions>

        <StackPanel Grid.Row="0">
            <TextBlock Text="AUTOCLICK" FontSize="24" FontWeight="Bold" Foreground="#26364A"/>
            <TextBlock Text="Sequência automática em duas posições fixas" FontSize="11" Foreground="#778395"/>
        </StackPanel>

        <GroupBox Grid.Row="1" Header="POSIÇÕES DE CLIQUE" Padding="10" Margin="0,8,0,10">
            <Grid>
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                </Grid.RowDefinitions>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>

                <TextBlock Grid.Row="0" Grid.Column="0" Text="Posição 1 — X" Margin="2,0,5,4"/>
                <TextBlock Grid.Row="0" Grid.Column="1" Text="Posição 1 — Y" Margin="2,0,5,4"/>
                <TextBox x:Name="TxtX1" Grid.Row="1" Grid.Column="0" Text="500" Margin="2,0,5,4"/>
                <TextBox x:Name="TxtY1" Grid.Row="1" Grid.Column="1" Text="300" Margin="2,0,5,4"/>
                <Button x:Name="BtnCapturar1" Grid.Row="1" Grid.Column="2" Content="Capturar" Width="88"/>

                <TextBlock Grid.Row="2" Grid.Column="0" Text="Posição 2 — X" Margin="2,8,5,4"/>
                <TextBlock Grid.Row="2" Grid.Column="1" Text="Posição 2 — Y" Margin="2,8,5,4"/>
                <TextBox x:Name="TxtX2" Grid.Row="3" Grid.Column="0" Text="800" Margin="2,0,5,2"/>
                <TextBox x:Name="TxtY2" Grid.Row="3" Grid.Column="1" Text="450" Margin="2,0,5,2"/>
                <Button x:Name="BtnCapturar2" Grid.Row="3" Grid.Column="2" Content="Capturar" Width="88"/>
            </Grid>
        </GroupBox>

        <GroupBox Grid.Row="2" Header="CONFIGURAÇÕES" Padding="10" Margin="0,0,0,10">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                </Grid.RowDefinitions>

                <StackPanel Grid.Row="0" Grid.Column="0" Margin="2,0,8,8">
                    <TextBlock Text="Intervalo entre cliques (ms)"/>
                    <TextBox x:Name="TxtIntervalo" Text="1000"/>
                </StackPanel>
                <StackPanel Grid.Row="0" Grid.Column="1" Margin="2,0,2,8">
                    <TextBlock Text="Tipo de clique"/>
                    <ComboBox x:Name="CmbTipo" Height="29" SelectedIndex="0">
                        <ComboBoxItem Content="Botão esquerdo"/>
                        <ComboBoxItem Content="Botão direito"/>
                    </ComboBox>
                </StackPanel>
                <CheckBox x:Name="ChkInfinito" Grid.Row="1" Grid.ColumnSpan="2"
                          Content="Repetir continuamente" IsChecked="True" Margin="2,2,2,8"/>
                <StackPanel x:Name="PainelCiclos" Grid.Row="2" Grid.ColumnSpan="2" Margin="2,0,2,0">
                    <TextBlock Text="Quantidade de ciclos completos (posição 1 + posição 2)"/>
                    <TextBox x:Name="TxtCiclos" Text="10"/>
                </StackPanel>
            </Grid>
        </GroupBox>

        <Border Grid.Row="3" Background="White" CornerRadius="8" Padding="12" Margin="0,0,0,10">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                    <TextBlock Text="CLIQUES REALIZADOS" FontSize="10" Foreground="#778395"/>
                    <TextBlock x:Name="LblCliques" Text="0" FontSize="25" FontWeight="Bold" Foreground="#087F91"/>
                </StackPanel>
                <StackPanel Grid.Column="1">
                    <TextBlock Text="CICLOS COMPLETOS" FontSize="10" Foreground="#778395"/>
                    <TextBlock x:Name="LblCiclos" Text="0" FontSize="25" FontWeight="Bold" Foreground="#087F91"/>
                </StackPanel>
                <TextBlock x:Name="LblStatus" Grid.Row="1" Grid.ColumnSpan="2"
                           Text="Aguardando início" Foreground="#778395" Margin="0,4,0,0"/>
            </Grid>
        </Border>

        <TextBlock Grid.Row="4" Text="Ordem: posição 1 → aguarda → posição 2 → aguarda → repete."
                   TextWrapping="Wrap" Foreground="#647184" FontSize="11"
                   VerticalAlignment="Top" Margin="2,2,2,0"/>

        <Grid Grid.Row="5">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>
            <Button x:Name="BtnIniciar" Content="INICIAR (F6)" Background="#087F91" Foreground="White"/>
            <Button x:Name="BtnParar" Grid.Column="1" Content="PARAR (F7)"
                    Background="#D9534F" Foreground="White" IsEnabled="False"/>
        </Grid>
    </Grid>
</Window>
'@

$Reader = New-Object System.Xml.XmlNodeReader($Xaml)
$Window = [Windows.Markup.XamlReader]::Load($Reader)

# Referências aos controles
$script:TxtX1 = $Window.FindName('TxtX1')
$script:TxtY1 = $Window.FindName('TxtY1')
$script:TxtX2 = $Window.FindName('TxtX2')
$script:TxtY2 = $Window.FindName('TxtY2')
$script:TxtIntervalo = $Window.FindName('TxtIntervalo')
$script:TxtCiclos = $Window.FindName('TxtCiclos')
$script:CmbTipo = $Window.FindName('CmbTipo')
$script:ChkInfinito = $Window.FindName('ChkInfinito')
$script:PainelCiclos = $Window.FindName('PainelCiclos')
$script:BtnIniciar = $Window.FindName('BtnIniciar')
$script:BtnParar = $Window.FindName('BtnParar')
$script:LblCliques = $Window.FindName('LblCliques')
$script:LblCiclos = $Window.FindName('LblCiclos')
$script:LblStatus = $Window.FindName('LblStatus')

# Estado da execução
$script:Executando = $false
$script:Cliques = 0
$script:Ciclos = 0
$script:ProximaPosicao = 0
$script:Posicoes = @()
$script:LimiteCiclos = 0
$script:BotaoDireito = $false
$script:TimerClique = $null
$script:TimerTeclas = $null
$script:F6Pressionado = $false
$script:F7Pressionado = $false

$Window.FindName('ChkInfinito').Add_Checked({
    $script:PainelCiclos.Visibility = [System.Windows.Visibility]::Collapsed
})
$Window.FindName('ChkInfinito').Add_Unchecked({
    $script:PainelCiclos.Visibility = [System.Windows.Visibility]::Visible
})

$Window.FindName('BtnCapturar1').Add_Click({
    $p = [System.Windows.Forms.Cursor]::Position
    $script:TxtX1.Text = [string]$p.X
    $script:TxtY1.Text = [string]$p.Y
})
$Window.FindName('BtnCapturar2').Add_Click({
    $p = [System.Windows.Forms.Cursor]::Position
    $script:TxtX2.Text = [string]$p.X
    $script:TxtY2.Text = [string]$p.Y
})

function Parar-AutoClick {
    if ($script:TimerClique) {
        $script:TimerClique.Stop()
        $script:TimerClique = $null
    }
    $script:Executando = $false
    $script:BtnIniciar.IsEnabled = $true
    $script:BtnParar.IsEnabled = $false
    if ($script:LblStatus) {
        $script:LblStatus.Text = 'Parado'
    }
}

function Executar-ProximoClique {
    if (-not $script:Executando) { return }

    $ponto = $script:Posicoes[$script:ProximaPosicao]
    $ok = [AutoClickMouseAPI]::SetCursorPos([int]$ponto.X, [int]$ponto.Y)
    if (-not $ok) {
        Parar-AutoClick
        [System.Windows.MessageBox]::Show('Não foi possível posicionar o cursor nessa coordenada.', 'AutoClick')
        return
    }

    [AutoClickMouseAPI]::Click($script:BotaoDireito)
    $script:Cliques++
    $script:LblCliques.Text = [string]$script:Cliques

    $script:ProximaPosicao++

    if ($script:ProximaPosicao -ge $script:Posicoes.Count) {
        $script:ProximaPosicao = 0
        $script:Ciclos++
        $script:LblCiclos.Text = [string]$script:Ciclos

        if ($script:LimiteCiclos -gt 0 -and $script:Ciclos -ge $script:LimiteCiclos) {
            Parar-AutoClick
            $script:LblStatus.Text = 'Quantidade de ciclos concluída'
        }
    }
}

function Iniciar-AutoClick {
    if ($script:Executando) { return }

    try {
        $x1 = 0; $y1 = 0; $x2 = 0; $y2 = 0; $intervalo = 0
        if (-not [int]::TryParse($script:TxtX1.Text, [ref]$x1) -or
            -not [int]::TryParse($script:TxtY1.Text, [ref]$y1) -or
            -not [int]::TryParse($script:TxtX2.Text, [ref]$x2) -or
            -not [int]::TryParse($script:TxtY2.Text, [ref]$y2)) {
            throw 'Informe números inteiros válidos para as quatro coordenadas.'
        }
        if (-not [int]::TryParse($script:TxtIntervalo.Text, [ref]$intervalo) -or $intervalo -lt 1) {
            throw 'O intervalo deve ser um número inteiro maior que zero.'
        }

        $limite = 0
        if (-not $script:ChkInfinito.IsChecked) {
            if (-not [int]::TryParse($script:TxtCiclos.Text, [ref]$limite) -or $limite -lt 1) {
                throw 'Informe uma quantidade de ciclos maior que zero.'
            }
        }

        $script:Posicoes = @(
            [pscustomobject]@{ X = $x1; Y = $y1 },
            [pscustomobject]@{ X = $x2; Y = $y2 }
        )
        $script:LimiteCiclos = $limite
        $script:BotaoDireito = ($script:CmbTipo.SelectedIndex -eq 1)
        $script:Cliques = 0
        $script:Ciclos = 0
        $script:ProximaPosicao = 0

        $script:LblCliques.Text = '0'
        $script:LblCiclos.Text = '0'
        $script:LblStatus.Text = 'Executando sequência...'
        $script:BtnIniciar.IsEnabled = $false
        $script:BtnParar.IsEnabled = $true
        $script:Executando = $true

        # Primeiro clique acontece imediatamente na posição 1.
        Executar-ProximoClique

        if ($script:Executando) {
            $script:TimerClique = New-Object System.Windows.Threading.DispatcherTimer
            $script:TimerClique.Interval = [TimeSpan]::FromMilliseconds($intervalo)
            $script:TimerClique.Add_Tick({
                Executar-ProximoClique
            })
            $script:TimerClique.Start()
        }
    }
    catch {
        [System.Windows.MessageBox]::Show($_.Exception.Message, 'Verifique as configurações',
            [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Warning) | Out-Null
    }
}

$script:BtnIniciar.Add_Click({ Iniciar-AutoClick })
$script:BtnParar.Add_Click({ Parar-AutoClick })

# Atalhos globais F6 (iniciar) e F7 (parar), enquanto o programa estiver aberto.
$script:TimerTeclas = New-Object System.Windows.Threading.DispatcherTimer
$script:TimerTeclas.Interval = [TimeSpan]::FromMilliseconds(60)
$script:TimerTeclas.Add_Tick({
    $f6Down = (([AutoClickMouseAPI]::GetAsyncKeyState(0x75) -band 0x8000) -ne 0)
    $f7Down = (([AutoClickMouseAPI]::GetAsyncKeyState(0x76) -band 0x8000) -ne 0)

    if ($f6Down -and -not $script:F6Pressionado) { Iniciar-AutoClick }
    if ($f7Down -and -not $script:F7Pressionado) { Parar-AutoClick }

    $script:F6Pressionado = $f6Down
    $script:F7Pressionado = $f7Down
})
$script:TimerTeclas.Start()

$Window.Add_Closed({
    Parar-AutoClick
    if ($script:TimerTeclas) {
        $script:TimerTeclas.Stop()
        $script:TimerTeclas = $null
    }
})

$null = $Window.ShowDialog()
