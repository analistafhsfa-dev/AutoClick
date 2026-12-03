$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms
# Biblioteca nativa do windows para posicionar o cursor, executar cliques e ler o estado de teclas/botões.
# Biblioteca necessaria, powershell nao permite movimentacao de cursor nativo no Windows
if (-not ([System.Management.Automation.PSTypeName]'AutoClickMouseAPI').Type) {
# Codigo em c# para movimentacao do Cursor que chama as funcoes nativas do WIndows pela Biblioteca "user32.dll"
# SetcursorPos move o mouse - mouse_event simula clicks - GetAsyncKeyState informa clicks mesmo fora da janela - GetWindowRect (Struct Rect ) devolve a posicao da janela e tamanho, guarda 4 valores de 4 posicoes
# Click faz o clique completo ao apertar e soltar botao, numeros, exem: 0x0002 mostram o lado da posicao, direito ou esquerdo
	Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

public static class AutoClickMouseAPI
{
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }

    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SetCursorPos(int X, int Y);

    [DllImport("user32.dll")]
    public static extern void mouse_event(uint flags, uint dx, uint dy, uint data, UIntPtr extraInfo);

    [DllImport("user32.dll")]
    public static extern short GetAsyncKeyState(int vKey);

    [DllImport("user32.dll")]
    public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);

    public static void Click(bool rightButton)
    {
        uint down = rightButton ? (uint)0x0008 : (uint)0x0002;
        uint up   = rightButton ? (uint)0x0010 : (uint)0x0004;

        mouse_event(down, 0, 0, 0, UIntPtr.Zero);
        mouse_event(up,   0, 0, 0, UIntPtr.Zero);
    }

    public static bool PointInWindow(IntPtr hWnd, int x, int y)
    {
        RECT r;
        if (!GetWindowRect(hWnd, out r)) return false;
        return x >= r.Left && x <= r.Right && y >= r.Top && y <= r.Bottom;
    }
}
"@
}
# XAML
# A janela usa SizeToContent="Height": ao expandir/reduzir Log ou Configurações, a altura se ajusta sozinha.
[xml]$Xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="AUTOCLICK 1.6"
        Width="480" SizeToContent="Height"
        MinWidth="480"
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
            <Setter Property="Background" Value="#DDE3EA"/>
            <Setter Property="Foreground" Value="#26364A"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="{x:Type Button}">
                        <Border x:Name="Borda" CornerRadius="10"
                                Background="{TemplateBinding Background}"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Borda" Property="Opacity" Value="0.85"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="Borda" Property="Opacity" Value="0.7"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="Borda" Property="Opacity" Value="0.45"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
        <Style TargetType="{x:Type TextBox}">
            <Setter Property="Height" Value="29"/>
            <Setter Property="Padding" Value="5,3"/>
            <Setter Property="VerticalContentAlignment" Value="Center"/>
        </Style>
    </Window.Resources>

    <Grid Margin="18">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <Grid Grid.Row="0" Margin="0,0,0,8">
			<Border Background="#F5F8FC" CornerRadius="8" Padding="14" Margin="0,0,0,16">
            <StackPanel HorizontalAlignment="Left">
                <TextBlock Text="🎯 AUTOCLICK" FontSize="24" FontWeight="Bold" Foreground="#26364A"/>
                <TextBlock Text="Grava cliques e repete a sequência" FontSize="11" Foreground="#778395"/>
            </StackPanel>
			</Border>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top">
				<Button x:Name="BtnSobre" Content="ⓘ" FontSize="16" Width="30" Height="32"
						Margin="0,20,6,0" ToolTip="Sobre"/>
                <Button x:Name="BtnAjuda" Content="?" FontSize="16" Width="30" Height="32"
                        Margin="0,20,6,0" ToolTip="Como usar"/>
                <Button x:Name="BtnConfig" Content="≡" FontSize="18" Width="30" Height="32"
                        Margin="0,20,6,0" ToolTip="Configurações"/>
            </StackPanel>
        </Grid>

        <GroupBox Grid.Row="1" Header="CAPTURA DE CLIQUES" Padding="10" Margin="0,0,0,10">
            <Grid>
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                </Grid.RowDefinitions>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="Auto"/>
                    <ColumnDefinition Width="Auto"/>
                    <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>

                <Button x:Name="BtnCaptura" Grid.Row="0" Grid.Column="0" Width="170"
                        Content="INICIAR CAPTURA (F8)" Background="#087F91" Foreground="White"/>
                <Button x:Name="BtnLog" Grid.Row="0" Grid.Column="1" Content="LOG - CLICKS" Width="100"/>
                <Button x:Name="BtnLimpar" Grid.Row="0" Grid.Column="2" Content="LIMPAR" Width="88"
                        HorizontalAlignment="Right"/>

                <TextBlock x:Name="LblCaptura" Grid.Row="1" Grid.ColumnSpan="3"
                           Text="Nenhum ponto capturado" Foreground="#647184" FontSize="11"
                           Margin="4,2,4,6"/>

                <ListBox x:Name="LstPontos" Grid.Row="2" Grid.ColumnSpan="3" Height="150" Margin="2,0,2,0"
                         Visibility="Collapsed"/>
            </Grid>
        </GroupBox>

        <GroupBox x:Name="GrpConfig" Grid.Row="2" Header="CONFIGURAÇÕES" Padding="10" Margin="0,0,0,10"
                  Visibility="Collapsed">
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
                    <TextBlock Text="Intervalo\Clicks (1000ms = 1seg)" Margin="0,0,0,0"/>
                    <TextBox x:Name="TxtIntervalo" Text="1000" Width="187"/>
                </StackPanel>
				
                <StackPanel Grid.Row="0" Grid.Column="1" Margin="2,0,2,8">
                    <TextBlock Text="Tipo de clique" Margin="20,0,0,0"/>
                    <ComboBox x:Name="CmbTipo" Height="29" Width="150" SelectedIndex="0">
                        <ComboBoxItem Content="Esquerdo + Direito"/>
                        <ComboBoxItem Content="Sempre esquerdo"/>
                        <ComboBoxItem Content="Sempre direito"/>
                    </ComboBox>
                </StackPanel>
                <CheckBox x:Name="ChkInfinito" Grid.Row="1" Grid.ColumnSpan="2"
                          Content="Repetir continuamente" IsChecked="True" Margin="2,2,2,8"/>
                <StackPanel x:Name="PainelCiclos" Grid.Row="2" Grid.ColumnSpan="2" Margin="2,0,2,0" Visibility="Collapsed">
                    <TextBlock Text="Quantidade de ciclos completos (todos os pontos da lista)"/>
                    <TextBox x:Name="TxtCiclos" Text="10"/>
                </StackPanel>
            </Grid>
        </GroupBox>

        <Border Grid.Row="3" Background="White" CornerRadius="8" Padding="12" Margin="0,0,0,10">
            <Grid>
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                </Grid.RowDefinitions>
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

        <TextBlock x:Name="TxtAjuda" Grid.Row="4" Visibility="Collapsed"
                   Text="COMO USAR: clique em INICIAR CAPTURA, clique nos locais desejados (cliques sobre esta janela são ignorados) e depois em ENCERRAR CAPTURA (ou F8). Em seguida, INICIAR (F6) repete a sequência na ordem gravada."
                   TextWrapping="Wrap" Foreground="#647184" FontSize="11"
                   VerticalAlignment="Top" Margin="2,2,2,10"/>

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
$script:TxtIntervalo = $Window.FindName('TxtIntervalo')
$script:TxtCiclos = $Window.FindName('TxtCiclos')
$script:CmbTipo = $Window.FindName('CmbTipo')
$script:ChkInfinito = $Window.FindName('ChkInfinito')
$script:PainelCiclos = $Window.FindName('PainelCiclos')
$script:GrpConfig = $Window.FindName('GrpConfig')
$script:BtnConfig = $Window.FindName('BtnConfig')
$script:BtnAjuda = $Window.FindName('BtnAjuda')
$script:TxtAjuda = $Window.FindName('TxtAjuda')
$script:BtnSobre = $Window.FindName('BtnSobre')
$script:BtnLog = $Window.FindName('BtnLog')
$script:BtnIniciar = $Window.FindName('BtnIniciar')
$script:BtnParar = $Window.FindName('BtnParar')
$script:BtnCaptura = $Window.FindName('BtnCaptura')
$script:BtnLimpar = $Window.FindName('BtnLimpar')
$script:LstPontos = $Window.FindName('LstPontos')
$script:LblCaptura = $Window.FindName('LblCaptura')
$script:LblCliques = $Window.FindName('LblCliques')
$script:LblCiclos = $Window.FindName('LblCiclos')
$script:LblStatus = $Window.FindName('LblStatus')

# Estado da execução
$script:Executando = $false
$script:Capturando = $false
$script:Cliques = 0
$script:Ciclos = 0
$script:ProximaPosicao = 0
$script:Capturados = New-Object System.Collections.ArrayList
$script:Posicoes = @()
$script:LimiteCiclos = 0
$script:ModoClique = 0
$script:TimerClique = $null
$script:TimerTeclas = $null
$script:TimerCaptura = $null
$script:F6Pressionado = $false
$script:F7Pressionado = $false
$script:F8Pressionado = $false
$script:EsqPressionado = $false
$script:DirPressionado = $false

$script:ChkInfinito.Add_Checked({
    $script:PainelCiclos.Visibility = [System.Windows.Visibility]::Collapsed
})
$script:ChkInfinito.Add_Unchecked({
    $script:PainelCiclos.Visibility = [System.Windows.Visibility]::Visible
})

# Botão Log: expande/reduz a lista de pontos clicados (inicia reduzida).
$script:BtnLog.Add_Click({
    if ($script:LstPontos.Visibility -eq [System.Windows.Visibility]::Visible) {
        $script:LstPontos.Visibility = [System.Windows.Visibility]::Collapsed
    }
    else {
        $script:LstPontos.Visibility = [System.Windows.Visibility]::Visible
    }
})

# Botão Sobre: abre um pop-up personalizado (sem a moldura padrão do Windows).
function Mostrar-Sobre {
    [xml]$XamlSobre = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Sobre" Width="340" SizeToContent="Height"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        ResizeMode="NoResize" ShowInTaskbar="False"
        WindowStartupLocation="CenterOwner" FontFamily="Segoe UI">
    <Window.Resources>
        <Style TargetType="{x:Type Button}">
            <Setter Property="Height" Value="36"/>
            <Setter Property="Padding" Value="8,4"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Background" Value="#087F91"/>
            <Setter Property="Foreground" Value="White"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="{x:Type Button}">
                        <Border x:Name="Borda" CornerRadius="10"
                                Background="{TemplateBinding Background}"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Borda" Property="Opacity" Value="0.85"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="Borda" Property="Opacity" Value="0.7"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Grid Margin="14">
        <Border x:Name="Cartao" Background="#F1F4F8" CornerRadius="14"
                BorderBrush="#D5DCE5" BorderThickness="1" Padding="22">
            <Border.Effect>
                <DropShadowEffect BlurRadius="14" ShadowDepth="2" Opacity="0.30"/>
            </Border.Effect>
            <StackPanel>
				<TextBlock Text="🎯 AUTOCLICK" FontSize="24" FontWeight="Bold"
						Foreground="#26364A" HorizontalAlignment="Center"/>
				<TextBlock Text="SOBRE" FontSize="11" Foreground="#778395"
						HorizontalAlignment="Center" Margin="0,0,0,14"/>
                <Border Background="White" CornerRadius="8" Padding="14" Margin="0,0,0,16">
                    <StackPanel>
                        <TextBlock Text="Desenvolvido por Guilherme Augusto" FontSize="13"
                                   Foreground="#26364A" TextAlignment="Center"
                                   TextWrapping="Wrap" Margin="0,0,0,6"/>
                        <TextBlock x:Name="TxtVersao" Text="Versão 1.6" FontSize="13" FontWeight="SemiBold"
									Foreground="#087F91" TextAlignment="Center" Margin="0,0,0,6"/>
                        <TextBlock Text="C# + Powershell + WPF" FontSize="12"
                                   Foreground="#647184" TextAlignment="Center"/>
                    </StackPanel>
                </Border>

                <Button x:Name="BtnFechar" Content="FECHAR"/>
            </StackPanel>
        </Border>
    </Grid>
</Window>
'@

    $leitor = New-Object System.Xml.XmlNodeReader($XamlSobre)
    $script:JanelaSobre = [Windows.Markup.XamlReader]::Load($leitor)
    $script:JanelaSobre.Owner = $Window

    $script:JanelaSobre.FindName('BtnFechar').Add_Click({ $script:JanelaSobre.Close() })
    # Arrastar pelo cartão e fechar com Esc.
    $script:JanelaSobre.FindName('Cartao').Add_MouseLeftButtonDown({ $script:JanelaSobre.DragMove() })
    $script:JanelaSobre.Add_KeyDown({
        param($s, $e)
        if ($e.Key -eq [System.Windows.Input.Key]::Escape) { $script:JanelaSobre.Close() }
    })
	    # Versão: troca de cor aleatória, com transição suave.
    $script:RndSobre = New-Object System.Random
    $script:PincelVersao = New-Object System.Windows.Media.SolidColorBrush ([System.Windows.Media.Color]::FromRgb(8, 127, 145))
    $script:JanelaSobre.FindName('TxtVersao').Foreground = $script:PincelVersao

    $script:TimerVersao = New-Object System.Windows.Threading.DispatcherTimer
    $script:TimerVersao.Interval = [TimeSpan]::FromMilliseconds(900)
    $script:TimerVersao.Add_Tick({
        # Matiz aleatório, saturação e brilho fixos (cores vivas e legíveis no fundo branco).
        $h = $script:RndSobre.Next(0, 360)
        $s = 0.85; $v = 0.75
        $c = $v * $s
        $x = $c * (1 - [math]::Abs((($h / 60) % 2) - 1))
        $m = $v - $c
        switch ([int][math]::Floor($h / 60)) {
            0 { $r = $c; $g = $x; $b = 0 }
            1 { $r = $x; $g = $c; $b = 0 }
            2 { $r = 0;  $g = $c; $b = $x }
            3 { $r = 0;  $g = $x; $b = $c }
            4 { $r = $x; $g = 0;  $b = $c }
            default { $r = $c; $g = 0; $b = $x }
        }
        $cor = [System.Windows.Media.Color]::FromRgb(
            [byte](($r + $m) * 255), [byte](($g + $m) * 255), [byte](($b + $m) * 255))

        $anim = New-Object System.Windows.Media.Animation.ColorAnimation
        $anim.To = $cor
        $anim.Duration = [TimeSpan]::FromMilliseconds(600)
        $script:PincelVersao.BeginAnimation([System.Windows.Media.SolidColorBrush]::ColorProperty, $anim)
    })
    $script:TimerVersao.Start()
    $script:JanelaSobre.Add_Closed({ $script:TimerVersao.Stop() })
    $null = $script:JanelaSobre.ShowDialog()
}

$script:BtnSobre.Add_Click({ Mostrar-Sobre })

# Botão engrenagem: expande/reduz o painel de configurações (inicia reduzido).
# Botão ?: expande/reduz o texto "Como usar" (inicia reduzido).
$script:BtnAjuda.Add_Click({
    if ($script:TxtAjuda.Visibility -eq [System.Windows.Visibility]::Visible) {
        $script:TxtAjuda.Visibility = [System.Windows.Visibility]::Collapsed
    }
    else {
        $script:TxtAjuda.Visibility = [System.Windows.Visibility]::Visible
    }
})

$script:BtnConfig.Add_Click({
    if ($script:GrpConfig.Visibility -eq [System.Windows.Visibility]::Visible) {
        $script:GrpConfig.Visibility = [System.Windows.Visibility]::Collapsed
    }
    else {
        $script:GrpConfig.Visibility = [System.Windows.Visibility]::Visible
    }
})

function Atualizar-InterfaceCaptura {
    $total = $script:Capturados.Count
    if ($script:Capturando) {
        $script:LblCaptura.Text = "Capturando... clique nos locais desejados ($total ponto(s) gravado(s))"
    }
    elseif ($total -eq 0) {
        $script:LblCaptura.Text = 'Nenhum ponto capturado'
    }
    else {
        $script:LblCaptura.Text = "$total ponto(s) gravado(s)"
    }
}

function Registrar-Clique([bool]$botaoDireito) {
    $p = [System.Windows.Forms.Cursor]::Position

    # Ignora cliques feitos sobre a própria janela (ex.: no botão de encerrar a captura).
    $hwnd = (New-Object System.Windows.Interop.WindowInteropHelper($Window)).Handle
    if ([AutoClickMouseAPI]::PointInWindow($hwnd, [int]$p.X, [int]$p.Y)) { return }

    $ponto = [pscustomobject]@{ X = [int]$p.X; Y = [int]$p.Y; Direito = $botaoDireito }
    [void]$script:Capturados.Add($ponto)

    $lado = if ($botaoDireito) { 'direito' } else { 'esquerdo' }
    $n = $script:Capturados.Count
    [void]$script:LstPontos.Items.Add(("{0}.  X = {1}, Y = {2}  ({3})" -f $n, $ponto.X, $ponto.Y, $lado))
    $script:LstPontos.ScrollIntoView($script:LstPontos.Items[$script:LstPontos.Items.Count - 1])
    Atualizar-InterfaceCaptura
}

function Alternar-Captura {
    if ($script:Executando) { return }

    if ($script:Capturando) {
        # Encerrar captura
        if ($script:TimerCaptura) {
            $script:TimerCaptura.Stop()
            $script:TimerCaptura = $null
        }
        $script:Capturando = $false
        $script:BtnCaptura.Content = 'INICIAR CAPTURA (F8)'
        $script:BtnCaptura.Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#087F91')
        $script:BtnLimpar.IsEnabled = $true
        $script:BtnIniciar.IsEnabled = $true
        $script:LblStatus.Text = 'Captura encerrada'
        Atualizar-InterfaceCaptura
        return
    }

    # Iniciar captura (começa uma nova gravação, descartando a anterior)
    $script:Capturados.Clear()
    $script:LstPontos.Items.Clear()
    $script:Capturando = $true
    $script:BtnCaptura.Content = 'ENCERRAR CAPTURA (F8)'
    $script:BtnCaptura.Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#D9534F')
    $script:BtnLimpar.IsEnabled = $false
    $script:BtnIniciar.IsEnabled = $false
    $script:LblStatus.Text = 'Capturando cliques...'
    Atualizar-InterfaceCaptura

    # Estado inicial dos botões, para não registrar o clique que acionou a captura.
    $script:EsqPressionado = (([AutoClickMouseAPI]::GetAsyncKeyState(0x01) -band 0x8000) -ne 0)
    $script:DirPressionado = (([AutoClickMouseAPI]::GetAsyncKeyState(0x02) -band 0x8000) -ne 0)

    $script:TimerCaptura = New-Object System.Windows.Threading.DispatcherTimer
    $script:TimerCaptura.Interval = [TimeSpan]::FromMilliseconds(10)
    $script:TimerCaptura.Add_Tick({
        $esq = (([AutoClickMouseAPI]::GetAsyncKeyState(0x01) -band 0x8000) -ne 0)
        $dir = (([AutoClickMouseAPI]::GetAsyncKeyState(0x02) -band 0x8000) -ne 0)

        if ($esq -and -not $script:EsqPressionado) { Registrar-Clique $false }
        if ($dir -and -not $script:DirPressionado) { Registrar-Clique $true }

        $script:EsqPressionado = $esq
        $script:DirPressionado = $dir
    })
    $script:TimerCaptura.Start()
}

$script:BtnCaptura.Add_Click({ Alternar-Captura })

$script:BtnLimpar.Add_Click({
    if ($script:Capturando -or $script:Executando) { return }
    $script:Capturados.Clear()
    $script:LstPontos.Items.Clear()
    $script:LblStatus.Text = 'Lista limpa'
    Atualizar-InterfaceCaptura
})

function Parar-AutoClick {
    if ($script:TimerClique) {
        $script:TimerClique.Stop()
        $script:TimerClique = $null
    }
    $script:Executando = $false
    $script:BtnIniciar.IsEnabled = (-not $script:Capturando)
    $script:BtnParar.IsEnabled = $false
    $script:BtnCaptura.IsEnabled = $true
    $script:BtnLimpar.IsEnabled = (-not $script:Capturando)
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

    switch ($script:ModoClique) {
        0 { $direito = [bool]$ponto.Direito }
        1 { $direito = $false }
        default { $direito = $true }
    }

    [AutoClickMouseAPI]::Click($direito)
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
    if ($script:Executando -or $script:Capturando) { return }

    try {
        if ($script:Capturados.Count -lt 1) {
            throw 'Capture pelo menos um ponto antes de iniciar.'
        }

        $intervalo = 0
        if (-not [int]::TryParse($script:TxtIntervalo.Text, [ref]$intervalo) -or $intervalo -lt 1) {
            throw 'O intervalo deve ser um número inteiro maior que zero.'
        }

        $limite = 0
        if (-not $script:ChkInfinito.IsChecked) {
            if (-not [int]::TryParse($script:TxtCiclos.Text, [ref]$limite) -or $limite -lt 1) {
                throw 'Informe uma quantidade de ciclos maior que zero.'
            }
        }

        $script:Posicoes = @($script:Capturados.ToArray())
        $script:LimiteCiclos = $limite
        $script:ModoClique = $script:CmbTipo.SelectedIndex
        $script:Cliques = 0
        $script:Ciclos = 0
        $script:ProximaPosicao = 0

        $script:LblCliques.Text = '0'
        $script:LblCiclos.Text = '0'
        $script:LblStatus.Text = 'Executando sequência...'
        $script:BtnIniciar.IsEnabled = $false
        $script:BtnParar.IsEnabled = $true
        $script:BtnCaptura.IsEnabled = $false
        $script:BtnLimpar.IsEnabled = $false
        $script:Executando = $true

        # Primeiro clique acontece imediatamente no primeiro ponto.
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

# Atalhos globais: F6 (iniciar), F7 (parar) e F8 (iniciar/encerrar captura), enquanto o programa estiver aberto.
$script:TimerTeclas = New-Object System.Windows.Threading.DispatcherTimer
$script:TimerTeclas.Interval = [TimeSpan]::FromMilliseconds(60)
$script:TimerTeclas.Add_Tick({
    $f6Down = (([AutoClickMouseAPI]::GetAsyncKeyState(0x75) -band 0x8000) -ne 0)
    $f7Down = (([AutoClickMouseAPI]::GetAsyncKeyState(0x76) -band 0x8000) -ne 0)
    $f8Down = (([AutoClickMouseAPI]::GetAsyncKeyState(0x77) -band 0x8000) -ne 0)

    if ($f6Down -and -not $script:F6Pressionado) { Iniciar-AutoClick }
    if ($f7Down -and -not $script:F7Pressionado) { Parar-AutoClick }
    if ($f8Down -and -not $script:F8Pressionado) { Alternar-Captura }

    $script:F6Pressionado = $f6Down
    $script:F7Pressionado = $f7Down
    $script:F8Pressionado = $f8Down
})
$script:TimerTeclas.Start()

$Window.Add_Closed({
    Parar-AutoClick
    if ($script:TimerCaptura) {
        $script:TimerCaptura.Stop()
        $script:TimerCaptura = $null
    }
    if ($script:TimerTeclas) {
        $script:TimerTeclas.Stop()
        $script:TimerTeclas = $null
    }
})

$null = $Window.ShowDialog()
