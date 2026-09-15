# App B2B (Flutter) — dados mockados, serviços prontos para o backend real

Este projeto foi criado sem o Flutter/Dart SDK disponível no ambiente que gerou
os arquivos, então **o código não foi compilado/testado automaticamente**.
Ele foi escrito com bastante cuidado seguindo os padrões oficiais do Drift,
Riverpod, go_router e WorkManager, mas o primeiro passo depois de copiar os
arquivos é rodar `flutter pub get` e `flutter analyze` no seu computador (veja
o passo a passo abaixo) e me avisar se algo não compilar.

## O que já está funcionando (com dados mockados)

- Login (mock — aceita qualquer usuário/senha não vazios).
- Ao logar: sincroniza o catálogo (categorias e produtos — modelo de 2
  níveis, sem subgrupo) a partir de `assets/mock/*.json`, salva tudo no
  banco local (SQLite via Drift) e agenda a sincronização automática em
  segundo plano de 1h em 1h (WorkManager).
- Tela **Início**: visual com banner de destaque, atalhos para Catálogo/
  Carrinho/Agenda, carrossel de produtos em destaque e próximos lembretes.
- Tela **Catálogo**: navegação categoria → produtos (2 níveis), busca por
  nome/código, detalhe do produto, adicionar ao carrinho, e botão **"Novo
  produto"** para cadastrar um produto novo (com opção de criar uma
  categoria nova na hora, digitando o nome) — gravado direto no banco
  local.
- Tela **Carrinho**: visual redesenhado com miniatura do produto, alterar
  quantidade, remover item, subtotal por item, total, "finalizar pedido"
  (simulado).
- Tela **Agenda/Lembretes**: criar, editar, concluir e excluir lembretes com
  data/hora, disparando uma notificação local no horário marcado.
- **Aparência de produto/categoria**: cada produto pode ter várias fotos
  (tirar com a câmera, escolher da galeria ou colar uma URL), reordenáveis
  — a primeira é a capa, e todas aparecem em slide no detalhe do produto.
  Categoria aceita uma única foto. Quando não há foto, dá para escolher um
  ícone + cor manualmente (tela "Aparência" no detalhe do produto, botão de
  lápis no card da categoria, ou na própria tela de cadastro). Sem foto e
  sem ícone escolhido, cai no ícone + cor automáticos (determinísticos pelo
  nome). Ver `lib/features/catalog/widgets/product_avatar.dart` e os
  demais arquivos em `lib/features/catalog/widgets/`.
- Tudo (catálogo, carrinho, lembretes, imagens/ícones escolhidos) é
  armazenado no banco local (SQLite), então o app funciona offline depois
  da primeira sincronização. Fotos tiradas/escolhidas ficam salvas na pasta
  de documentos do próprio app (não na galeria do sistema).

## Como ligar o serviço real depois

Toda a camada de dados fala apenas com **interfaces**
(`ProductCatalogRemoteService` e `AuthRemoteService`), nunca diretamente com
Dio/HTTP ou com dados mockados. Isso significa que a UI, os repositórios e o
banco local não precisam mudar quando o backend real estiver disponível.

Passos para ligar o serviço real:

1. Ajuste a URL base e os caminhos em
   `lib/data/remote/api/endpoints.dart`.
2. Confira se o formato de resposta da API bate com os `fromJson` de
   `lib/data/remote/models/*.dart` (ajuste se o backend usar nomes de campo
   diferentes).
3. Em `lib/providers/providers.dart`, troque:
   ```dart
   final productCatalogRemoteServiceProvider =
       Provider<ProductCatalogRemoteService>((ref) {
     return MockProductCatalogRemoteService();
   });
   ```
   por:
   ```dart
   final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

   final productCatalogRemoteServiceProvider =
       Provider<ProductCatalogRemoteService>((ref) {
     return HttpProductCatalogRemoteService(ref.watch(apiClientProvider));
   });
   ```
   e o mesmo para `authRemoteServiceProvider` com `HttpAuthRemoteService`.
4. Nada mais precisa mudar — telas, repositórios e o banco local continuam
   iguais.

As implementações reais (`lib/data/remote/real/*.dart`) já existem e estão
prontas, só não estão "plugadas" por padrão.

## Passo a passo para rodar o projeto

Estes arquivos contêm apenas o código Dart do app (`lib/`), o `pubspec.yaml`
e os assets mockados — **as pastas nativas `android/` e `ios/` ainda
precisam ser geradas pelo Flutter**, porque elas dependem da versão exata do
Flutter/Gradle/Xcode instalada no seu computador.

1. Abra um terminal na pasta do projeto e rode:
   ```bash
   flutter create . --org br.com.jsleiman --project-name app_b2b_teste
   ```
   Isso gera `android/`, `ios/`, `web/` etc. **sem sobrescrever** o
   `pubspec.yaml`/`lib/` que já existem.
2. Instale as dependências:
   ```bash
   flutter pub get
   ```
3. Gere o código do Drift (obrigatório sempre que uma tabela mudar):
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```
4. Faça os ajustes nativos abaixo (notificações + WorkManager).
5. Rode o app:
   ```bash
   flutter run
   ```
6. Se aparecer algum erro de análise/compilação, rode `flutter analyze` e
   me mande a saída — eu não consegui compilar este projeto no ambiente em
   que ele foi gerado, então pode haver pequenos ajustes de versão de
   pacote a fazer.

### Ajustes nativos — Android

Em `android/app/src/main/AndroidManifest.xml`, dentro da tag `<manifest>`,
garanta que existem (a de `INTERNET` normalmente já vem por padrão):

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
```

Isso já é suficiente para notificações "inexatas" (o padrão usado neste
projeto, ver `lib/services/notifications/notification_service.dart`). Se
quiser notificações no segundo exato, adicione também:

```xml
<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
```

e troque `AndroidScheduleMode.inexactAllowWhileIdle` por
`AndroidScheduleMode.exactAllowWhileIdle` no `notification_service.dart`.

O WorkManager (sincronização de 1h em 1h) não exige nenhuma permissão ou
configuração extra no Android — funciona automaticamente depois do
`flutter pub get`.

### Ajustes nativos — iOS

O iOS não garante execução periódica em segundo plano com precisão de 1h —
o sistema (BGTaskScheduler) decide quando rodar para economizar bateria.
Ainda assim, para habilitar o melhor esforço possível:

1. No Xcode, abra `ios/Runner.xcworkspace`, selecione o target `Runner` →
   aba **Signing & Capabilities** → **+ Capability** → **Background
   Modes** → marque **Background fetch** e **Background processing**.
2. Em `ios/Runner/Info.plist`, adicione:
   ```xml
   <key>BGTaskSchedulerPermittedIdentifiers</key>
   <array>
     <string>br.com.jsleiman.appb2bteste.catalogSync</string>
   </array>
   ```
   (o mesmo valor de `syncTaskName` em
   `lib/services/sync/background_sync_manager.dart`).
3. Em `ios/Runner/AppDelegate.swift`, registre o plugin do WorkManager
   (necessário apenas no iOS):
   ```swift
   import UIKit
   import Flutter
   import workmanager

   @main
   @objc class AppDelegate: FlutterAppDelegate {
     override func application(
       _ application: UIApplication,
       didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
     ) -> Bool {
       WorkmanagerPlugin.setPluginRegistrantCallback { registry in
         GeneratedPluginRegistrant.register(with: registry)
       }
       WorkmanagerPlugin.registerTask(
         withIdentifier: "br.com.jsleiman.appb2bteste.catalogSync"
       )
       GeneratedPluginRegistrant.register(with: self)
       return super.application(application, didFinishLaunchingWithOptions: launchOptions)
     }
   }
   ```
4. Para notificações locais funcionarem também com o app fechado/em
   background, nenhuma configuração extra é necessária — o
   `flutter_local_notifications` já cuida disso.

## Estrutura do projeto

```
lib/
  domain/entities/        Modelos de domínio puros (Product, Reminder, ...)
  data/
    local/                Drift: tabelas, DAOs, banco de dados
    remote/                Contratos (interfaces), DTOs
      mock/                 Implementações mockadas (ATIVAS por padrão)
      real/                 Implementações HTTP reais (PRONTAS, não usadas ainda)
      api/                  Cliente Dio + endpoints
    repositories/          Une remoto (mock/real) + banco local; usado pela UI
  features/
    auth/                  Login + controlador de sessão
    home/                  Tela inicial
    catalog/               Catálogo (categorias/produtos, busca, detalhe, novo produto)
    cart/                  Carrinho
    reminders/             Agenda/lembretes + notificações
  services/
    notifications/         Agendamento de notificações locais
    sync/                  Registro da sincronização periódica (WorkManager)
  providers/providers.dart  Wiring central do Riverpod (troque mock->real aqui)
  core/                    Tema, rotas (go_router), constantes
assets/mock/               JSON mockado de categorias/produtos
```

## Decisões técnicas (conforme conversamos)

- **Gerenciamento de estado:** Riverpod (`flutter_riverpod`).
- **Banco local:** Drift (SQLite), com uma tabela por entidade e DAOs
  separados por área (catálogo, carrinho, lembretes, metadados de sync).
- **Sincronização em background:** WorkManager, tarefa periódica de 1h.
  Funciona de forma confiável com o app fechado no Android; no iOS depende
  do BGTaskScheduler do sistema (sem garantia de horário exato).
- **Notificações:** `flutter_local_notifications` + `timezone`, fuso fixo
  em `America/Sao_Paulo` (fácil de trocar por detecção automática depois,
  com o pacote `flutter_timezone`, se necessário).
