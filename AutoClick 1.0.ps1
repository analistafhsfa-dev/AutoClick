$ErrorActionPreference = "Stop"

trap {
    Write-Host "`nERRO AO INICIAR AUTOCLICK" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Yellow
    Write-Host $_.ScriptStackTrace -ForegroundColor Gray

    Read-Host "`nPressione ENTER para sair"
    break
}

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms

Add-Type @"
using System;
using System.Runtime.InteropServices;

public class MouseAPI
{
    [DllImport("user32.dll")]
    public static extern bool SetCursorPos(int X, int Y);

    [DllImport("user32.dll")]
    public static extern void mouse_event(uint flags, uint dx, uint dy, uint data, UIntPtr extraInfo);

    [DllImport("user32.dll")]
    public static extern short GetAsyncKeyState(int vKey);

    public static void Click(bool right)
    {
        uint down = right ? (uint)0x0008 : (uint)0x0002;
	uint up   = right ? (uint)0x0010 : (uint)0x0004;

        mouse_event(down, 0, 0, 0, UIntPtr.Zero);
        mouse_event(up, 0, 0, 0, UIntPtr.Zero);
    }
}
"@

[xml]$XAML = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="AutoClick"
        Height="570" Width="430"
        WindowStartupLocation="CenterScreen"
        ResizeMode="NoResize"
        Background="#F1F4F8"
        FontFamily="Segoe UI">

    <Window.Resources>
        <Style TargetType="Button">
            <Setter Property="Height" Value="38"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Margin" Value="4"/>
        </Style>
    </Window.Resources>

    <Grid Margin="20">
        <Grid.RowDefinitions>
            <RowDefinition Height="55"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="75"/>
        </Grid.RowDefinitions>

        <StackPanel>
            <TextBlock Text="AUTOCLICK"
                       FontSize="24"
                       FontWeight="Bold"
                       Foreground="#26364A"/>

            <TextBlock Text="Automação de cliques em posição fixa"
                       Foreground="#778395"
                       FontSize="11"/>
        </StackPanel>

        <StackPanel Grid.Row="1" Margin="0,15,0,0">

            <GroupBox Header="POSIÇÃO DO MOUSE" Padding="10" Margin="0,0,0,12">
                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition/>
                        <ColumnDefinition/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>

                    <StackPanel>
                        <TextBlock Text="Coordenada X"/>
                        <TextBox x:Name="TxtX" Text="500" Height="30"/>
                    </StackPanel>

                    <StackPanel Grid.Column="1" Margin="8,0">
                        <TextBlock Text="Coordenada Y"/>
                        <TextBox x:Name="TxtY" Text="500" Height="30"/>
                    </StackPanel>

                    <Button x:Name="BtnCapturar"
                            Grid.Column="2"
                            Content="Capturar"
                            Width="85"
                            VerticalAlignment="Bottom"/>
                </Grid>
            </GroupBox>

            <GroupBox Header="CONFIGURAÇÕES" Padding="10" Margin="0,0,0,12">
                <StackPanel>

                    <TextBlock Text="Intervalo entre cliques (ms)"/>
                    <TextBox x:Name="TxtIntervalo"
                             Text="1000"
                             Height="30"
                             Margin="0,4,0,10"/>

                    <TextBlock Text="Tipo de clique"/>
                    <ComboBox x:Name="CmbTipo" Height="30" SelectedIndex="0">
                        <ComboBoxItem Content="Botão esquerdo"/>
                        <ComboBoxItem Content="Botão direito"/>
                    </ComboBox>

                    <CheckBox x:Name="ChkInfinito"
                              Content="Executar continuamente"
                              IsChecked="True"
                              Margin="0,12,0,8"/>

                    <StackPanel x:Name="PainelQuantidade">
                        <TextBlock Text="Quantidade de cliques"/>
                        <TextBox x:Name="TxtQuantidade"
                                 Text="100"
                                 Height="30"/>
                    </StackPanel>

                </StackPanel>
            </GroupBox>

            <Border Background="White"
                    CornerRadius="8"
                    Padding="12"
                    Margin="0,0,0,10">
                <StackPanel>
                    <TextBlock Text="CLIQUES REALIZADOS"
                               FontSize="10"
                               Foreground="#778395"/>
                    <TextBlock x:Name="LblContador"
                               Text="0"
                               FontSize="28"
                               FontWeight="Bold"
                               Foreground="#087F91"/>
                    <TextBlock x:Name="LblStatus"
                               Text="Aguardando início"
                               Foreground="#778395"/>
                </StackPanel>
            </Border>

        </StackPanel>

        <Grid Grid.Row="2">
            <Grid.ColumnDefinitions>
                <ColumnDefinition/>
                <ColumnDefinition/>
            </Grid.ColumnDefinitions>

            <Button x:Name="BtnIniciar"
                    Content="INICIAR (F6)"
                    Background="#087F91"
                    Foreground="White"/>

            <Button x:Name="BtnParar"
                    Grid.Column="1"
                    Content="PARAR (F7)"
                    Background="#D9534F"
                    Foreground="White"
                    IsEnabled="False"/>
        </Grid>

    </Grid>
</Window>
"@

$Reader = New-Object System.Xml.XmlNodeReader $XAML
$Window = [Windows.Markup.XamlReader]::Load($Reader)

$TxtX = $Window.FindName("TxtX")
$TxtY = $Window.FindName("TxtY")
$TxtIntervalo = $Window.FindName("TxtIntervalo")
$TxtQuantidade = $Window.FindName("TxtQuantidade")
$CmbTipo = $Window.FindName("CmbTipo")
$ChkInfinito = $Window.FindName("ChkInfinito")
$PainelQuantidade = $Window.FindName("PainelQuantidade")
$BtnCapturar = $Window.FindName("BtnCapturar")
$BtnIniciar = $Window.FindName("BtnIniciar")
$BtnParar = $Window.FindName("BtnParar")
$LblContador = $Window.FindName("LblContador")
$LblStatus = $Window.FindName("LblStatus")

$script:Executando = $false
$script:Cliques = 0
$script:Timer = $null
$script:HotkeyTimer = $null

$ChkInfinito.Add_Checked({
    $PainelQuantidade.Visibility = "Collapsed"
})

$ChkInfinito.Add_Unchecked({
    $PainelQuantidade.Visibility = "Visible"
})

$BtnCapturar.Add_Click({
    $Pos = [System.Windows.Forms.Cursor]::Position
    $TxtX.Text = $Pos.X
    $TxtY.Text = $Pos.Y
})

function Parar-AutoClick {

    $script:Executando = $false

    if ($script:Timer) {
        $script:Timer.Stop()
        $script:Timer.Dispose()
        $script:Timer = $null
    }

    $BtnIniciar.IsEnabled = $true
    $BtnParar.IsEnabled = $false
    $LblStatus.Text = "Execução finalizada"
}

function Iniciar-AutoClick {

    if ($script:Executando) {
        return
    }

    try {
        $X = [int]$TxtX.Text
        $Y = [int]$TxtY.Text
        $Intervalo = [int]$TxtIntervalo.Text

        if ($Intervalo -lt 1) {
            throw "O intervalo deve ser maior que zero."
        }

        if (-not $ChkInfinito.IsChecked) {
            $Quantidade = [int]$TxtQuantidade.Text

            if ($Quantidade -lt 1) {
                throw "Informe uma quantidade válida."
            }
        }
    }
    catch {
        [System.Windows.MessageBox]::Show($_.Exception.Message)
        return
    }

    $script:Cliques = 0
    $LblContador.Text = "0"

    $script:Executando = $true

    $BtnIniciar.IsEnabled = $false
    $BtnParar.IsEnabled = $true

    $LblStatus.Text = "Executando..."

    $script:Timer = New-Object System.Windows.Threading.DispatcherTimer
    $script:Timer.Interval = [TimeSpan]::FromMilliseconds($Intervalo)

    $script:Timer.Add_Tick({

        if (-not $script:Executando) {
            return
        }

        if (-not $ChkInfinito.IsChecked -and
            $script:Cliques -ge $Quantidade) {
            Parar-AutoClick
            return
        }

        [MouseAPI]::SetCursorPos($X, $Y) | Out-Null

        $Direito = ($CmbTipo.SelectedIndex -eq 1)

        [MouseAPI]::Click($Direito)

        $script:Cliques++
        $LblContador.Text = $script:Cliques.ToString()

        if (-not $ChkInfinito.IsChecked -and
            $script:Cliques -ge $Quantidade) {
            Parar-AutoClick
        }
    })

    $script:Timer.Start()
}

$BtnIniciar.Add_Click({
    Iniciar-AutoClick
})

$BtnParar.Add_Click({
    Parar-AutoClick
})

# Atalhos globais F6 e F7
$script:HotkeyTimer = New-Object System.Windows.Threading.DispatcherTimer
$script:HotkeyTimer.Interval = [TimeSpan]::FromMilliseconds(100)

$script:HotkeyTimer.Add_Tick({

    if ([MouseAPI]::GetAsyncKeyState(0x75) -band 1) {
        Iniciar-AutoClick
    }

    if ([MouseAPI]::GetAsyncKeyState(0x76) -band 1) {
        Parar-AutoClick
    }
})

$script:HotkeyTimer.Start()

$Window.Add_Closed({
    Parar-AutoClick

    if ($script:HotkeyTimer) {
        $script:HotkeyTimer.Stop()
    }
})

$Window.ShowDialog() | Out-Null
