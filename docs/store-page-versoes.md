# Store Page: versões, o que a Apple deixa mudar e quando

Notas para a Store Page do board 106 (README-DS §20). Conferidas em 29 de dezembro de 2026 com a documentação da Apple, o OpenAPI 4.6.1 da App Store Connect API e o código do fastlane. Nada foi testado com escrita em um app real.

## Resposta curta

- **Promotional Text** da versão publicada muda a qualquer hora, também pela API.
- **Name, Subtitle e Privacy Policy URL** não mudam com a versão publicada. A frase antiga "Name, Subtitle and Privacy Policy URL are app-level and stay editable" estava errada nos três.
- **Copyright** e as **informações para o App Review** mudam a qualquer hora. No board 106 a página General trava inteira; pela regra da Apple, Copyright fica de fora da trava.
- A API **não diz, campo por campo, o que é editável**. Ela devolve o estado da versão (`appVersionState`) e o do app info (`AppInfo.state`). O Atlas lê esses dois estados e aplica a tabela da Apple.
- **Cancelar o envio pela API** funciona enquanto o envio está em `WAITING_FOR_REVIEW` ou `IN_REVIEW`. Aprovada e ainda não lançada, só pelo site.

## 1. Campos e estados

"A qualquer hora" quer dizer a coluna *Editable* da página *Required, localizable, and editable properties*: "edited at any time without submitting a new version of your app".

| Campo | Recurso na API | Quando muda |
|---|---|---|
| Promotional Text | `appStoreVersionLocalizations` | A qualquer hora |
| Description, Keywords, What's New, Support URL, Marketing URL | `appStoreVersionLocalizations` | Só em estado editável |
| Name, Subtitle, Privacy Policy URL | `appInfoLocalizations` | Só em estado editável (o do app info) |
| Primary e Secondary Category | `appInfos` | Só em estado editável (o do app info) |
| Content Rights | `apps.contentRightsDeclaration` | Só com uma versão nova |
| Copyright | `appStoreVersions.copyright` | A qualquer hora |
| Version Release | `appStoreVersions.releaseType` | Só com uma versão nova |
| App Review (contato, notas) | `appStoreReviewDetails` | A qualquer hora |
| Primary Language | `apps.primaryLocale` | A qualquer hora |
| Screenshots e App Previews | versão | Só em estado editável, com a exceção abaixo |

O que a Apple escreve:

- *App Store Version Localizations*, na documentação da API: "You can update the Promotional Text for your version at any time. Update other attributes when your app is in an editable state."
- *App Info Localizations*, na documentação da API: "You can update localized metadata when your app is in an editable state."
- *App information*, na Ajuda, sobre o nome: muda quando "you create a new version or the status of the app version permits editing this property".

### Estados da versão

Coluna *Editable* da página *App and submission statuses*.

| Estado | A Apple deixa editar | No Atlas |
|---|---|---|
| `PREPARE_FOR_SUBMISSION` | Sim | Next Version, para escrever |
| `READY_FOR_REVIEW` | Sim, menos imagens e vídeos | Next Version, para escrever |
| `REJECTED`, `METADATA_REJECTED`, `DEVELOPER_REJECTED` | Sim | Next Version, para escrever |
| `INVALID_BINARY` | Sim | Next Version, para escrever (falta um build novo) |
| `WAITING_FOR_REVIEW` | Algumas informações; imagens e vídeos não | Para ler, com Cancel Submission… (escolha do design) |
| `WAITING_FOR_EXPORT_COMPLIANCE`, `ACCEPTED` | Sim | Para ler: já está com a Apple (escolha do design) |
| `IN_REVIEW` | Não | Para ler, com Cancel Submission… |
| `PENDING_DEVELOPER_RELEASE` | Não | Para ler, com Release {versão} Now |
| `PENDING_APPLE_RELEASE`, `PROCESSING_FOR_DISTRIBUTION` | Não | Para ler: aprovada, sem botão |
| `READY_FOR_DISTRIBUTION` | Não (só o que muda a qualquer hora) | On the App Store |

Em `WAITING_FOR_REVIEW` a Apple é mais aberta que o design: dá para mudar parte dos textos sem cancelar, mas ela não lista quais. O Atlas segue o §20 e pede para cancelar antes.

Se a Apple recusar uma mudança que a tabela permite, vale a recusa: ela aparece no Review & Push pela `AppleErrorCopy`.

## 2. Promotional Text da versão publicada

Pode: `PATCH /v1/appStoreVersionLocalizations/{id}` com `promotionalText`, no id da localização da versão que está no ar. O fastlane faz o mesmo há anos (`edit_live`, `LOCALISED_LIVE_VALUES` inclui `promotional_text`). Vai ao ar sem revisão e sem versão nova.

Um idioma que a versão no ar não tem não pode ser criado nela: ele entra com a próxima versão.

## 3. Cancelar o envio

`PATCH /v1/reviewSubmissions/{id}` com `canceled: true`. O envio passa por `CANCELING` e a versão volta como `DEVELOPER_REJECTED`, editável. Reenviar começa a revisão de novo.

- A Ajuda diz que dá para tirar da revisão em Waiting for Export Compliance, Waiting for Review, In Review, Pending Developer Release e Pending Apple Release.
- Pela API, só achei caminho documentado com o envio aberto (`WAITING_FOR_REVIEW`, `IN_REVIEW`). Aprovada, o envio já está `COMPLETE`: sobra o site do App Store Connect.
- Nos fóruns da Apple há relatos de 409 ao cancelar em `IN_REVIEW` e de envios presos em `CANCELING`. O Atlas mostra o erro e deixa tentar de novo.

## 4. App Information → General com a versão na Apple

| Campo | Com a versão na Apple |
|---|---|
| Copyright | Continua editável (a Apple marca *Editable*) |
| Primary e Secondary Category | Travado |
| Version Release | Travado |
| Content Rights | Travado |

É diferente do board 106, que trava os quatro. O pedido diz para seguir a API.

## 5. A próxima versão

- A Apple só aceita uma versão nova quando a atual está em Ready for Distribution, e uma por plataforma.
- Ao criar, ela copia os textos da versão anterior. What's New começa vazio e é obrigatório em atualizações.
- Criar é `POST /v1/appStoreVersions` (`platform`, `versionString`). A resposta traz o id; as localizações são lidas depois.
- O app info "da próxima versão" nasce junto. É nele que Name, Subtitle, Privacy Policy URL e categorias mudam.

**Rascunho no Atlas.** Começar a próxima versão não chama a Apple. Fica salvo neste Mac: a plataforma, o número (última parte + 1, dá para trocar) e só o que mudou em relação ao que está no ar. O texto que não mudou acompanha a loja. No primeiro Review & Push vai primeiro a criação e depois os textos; se a criação falhar, nada mais é enviado e o rascunho continua inteiro.

**Se a próxima versão já existir no App Store Connect**, criada no site ou por outra ferramenta, o Atlas usa essa, com o número dela. O que estava escrito no rascunho passa para ela.

## Fontes

- https://developer.apple.com/help/app-store-connect/reference/app-information/required-localizable-and-editable-properties/
- https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-submission-statuses/
- https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/
- https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/
- https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/remove-a-submission-from-review/
- https://developer.apple.com/help/app-store-connect/update-your-app/create-a-new-version/
- https://developer.apple.com/documentation/appstoreconnectapi/app-store-version-localizations
- https://developer.apple.com/documentation/appstoreconnectapi/app-info-localizations
- OpenAPI 4.6.1: `AppVersionState`, `AppInfo.state`, `AppStoreVersionUpdateRequest`, `ReviewSubmissionUpdateRequest`
- https://github.com/fastlane/fastlane/blob/master/deliver/lib/deliver/upload_metadata.rb
