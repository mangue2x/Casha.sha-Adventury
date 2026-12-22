# Testar no celular

A cada mudança no jogo enviada para a `main`, o GitHub Actions roda os testes e gera os
instaladores de teste em
<https://github.com/mangue2x/Casha.sha-Adventury/releases/tag/teste-celular>.

Para gerar de novo sem mudar nada: aba **Actions** → **Jogo no celular** → **Run workflow**.

O `casha-iphone.ipa` é montado em Linux: o app já compilado (o molde) recebe o jogo e a
versão novos. Um Mac do GitHub só é usado quando muda o ícone, a imagem de abertura, as
opções de iOS, a tela ou a versão do Godot. O molde fica no rascunho de release
`iphone-molde`, que só quem edita o repositório vê; não apague nem publique. Se faltar Mac
justo nessa hora, a etapa falha: use **Re-run failed jobs** mais tarde.

## iPhone, usando um PC com Windows

Precisa de cabo USB e de um Apple ID grátis. Não precisa de Mac.

1. No PC, instale o iTunes baixado do site da Apple
   (<https://www.apple.com/itunes/download/win64>). A versão da Microsoft Store não
   funciona com o Sideloadly.
2. Instale o Sideloadly: <https://sideloadly.io>.
3. Baixe o `casha-iphone.ipa` no link do começo desta página.
4. Ligue o iPhone no PC pelo cabo e toque em **Confiar**.
5. Abra o Sideloadly, arraste o IPA para ele, digite o Apple ID e clique em **Start**.
6. No iPhone, em **Ajustes → Geral → VPN e Gerenciamento de Dispositivo**, toque no
   Apple ID e em **Confiar**.
7. No iOS 16 ou mais novo, ligue **Ajustes → Privacidade e Segurança → Modo de
   Desenvolvedor** e reinicie o iPhone quando ele pedir.
8. Abra o Casha.sha.

Com Apple ID grátis, o app vence em 7 dias. Para renovar, repita o passo 5 com o mesmo
Apple ID, sem apagar o app.

## Android

1. No celular, baixe o `casha-android.apk` no link do começo desta página.
2. Abra o arquivo e permita a instalação de fontes desconhecidas quando o Android pedir.

Se uma versão nova não instalar por cima da antiga, desinstale a antiga primeiro. Isso
apaga o save.

## Como jogar a demo

Arraste o dedo em qualquer lugar livre da tela para andar. Os botões **Salvar** e
**Carregar** ficam no canto superior direito.
