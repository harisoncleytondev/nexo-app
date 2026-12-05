# AGENTS.md

## 1. Objetivo

Este arquivo define as regras obrigatórias para agentes de IA que trabalham neste projeto.

As instruções devem ser seguidas em todas as tarefas, salvo quando o usuário fornecer uma instrução explícita que as substitua.

Prioridades:

1. Respeitar as solicitações do usuário.
2. Preservar a integridade do código existente.
3. Respeitar a arquitetura e os padrões do projeto.
4. Manter um histórico Git organizado.
5. Evitar alterações desnecessárias fora do escopo solicitado.

## 2. Idioma e nomenclatura

### 2.1. Código em inglês

Todo identificador técnico deve utilizar inglês, incluindo:

- Variáveis e constantes.
- Classes, interfaces, tipos e enums.
- Funções, métodos, hooks, componentes e parâmetros.
- Objetos, propriedades e campos.
- DTOs, entidades e modelos.
- Nomes de arquivos e diretórios relacionados ao código.
- Nomes de tabelas, coleções e colunas, quando aplicável.
- Mensagens de erro, exceções e logs técnicos.
- Nomes de testes e comentários técnicos.

Exemplos:

```ts
const userEmail = "user@example.com";
const isAccountActive = true;

async function findUserByEmail(email: string): Promise<User | null> {
  // Implementation
}
```

Evite identificadores em português, como `emailUsuario`, `buscarUsuario` e `contaAtiva`.

Utilize nomes claros, descritivos e consistentes com as convenções da linguagem utilizada.

### 2.2. Mensagens de erro e logs

Mensagens de erro, exceções e logs técnicos devem ser escritos em inglês.

Exemplos:

```text
User not found.
Invalid credentials.
Access token has expired.
Failed to process payment.
```

Não traduza mensagens técnicas existentes sem necessidade.

### 2.3. Conteúdo destinado ao usuário

Textos de interface, notificações e mensagens funcionais devem utilizar o idioma definido pelo projeto.

Se não houver uma definição diferente e o público for brasileiro, utilize português brasileiro (pt-BR).

Essa regra não altera a exigência de que identificadores, erros técnicos e logs sejam escritos em inglês.

## 3. Git e branches

### 3.1. Branch padrão

A branch padrão de trabalho é `develop`.

Todas as implementações, correções e refatorações devem ser realizadas nessa branch, salvo autorização explícita do usuário para trabalhar em outra.

Antes de iniciar uma tarefa:

1. Identifique o repositório correto.
2. Verifique a branch atual.
3. Verifique o estado do diretório de trabalho.
4. Consulte o histórico recente quando necessário.
5. Confirme que é seguro trabalhar na branch `develop`.

Se estiver em outra branch, mude para `develop` antes de implementar, desde que isso não coloque alterações existentes em risco.

Se a branch não existir localmente, verifique se existe no remoto. Não crie uma branch alternativa silenciosamente.

Se não for possível mudar de branch com segurança, interrompa a operação e informe o motivo ao usuário.

### 3.2. Permanência na develop

Após concluir uma tarefa, permaneça na branch `develop`.

Não crie, altere ou utilize outras branches por iniciativa própria.

O usuário pode autorizar explicitamente a utilização de outra branch.

Não faça merge, rebase ou cherry-pick de outras branches sem autorização quando essas operações alterarem o histórico ou incorporarem alterações externas à tarefa.

### 3.3. Proteção das alterações existentes

Antes de editar arquivos, verifique as alterações pendentes com Git.

Regras obrigatórias:

- Nunca descarte alterações do usuário.
- Nunca sobrescreva alterações preexistentes sem necessidade.
- Nunca execute `git reset --hard`, `git clean -fd`, `git checkout -- .` ou operações destrutivas equivalentes por iniciativa própria.
- Não utilize `git stash` para esconder alterações do usuário sem autorização.
- Não inclua no commit arquivos que não pertençam à tarefa.
- Não reverta alterações alheias ao escopo solicitado.
- Não force atualizações de branches remotas.

Se houver alterações preexistentes, identifique quais arquivos pertencem à tarefa atual e preserve os demais.

Se não for possível separar as alterações com segurança, não faça o commit. Explique o problema ao usuário.

### 3.4. Commits locais

O agente está autorizado a criar commits locais sem solicitar confirmação adicional quando o usuário pedir uma implementação, correção, refatoração ou outra alteração concreta.

Antes de commitar:

1. Revise o diff.
2. Confira os arquivos modificados.
3. Verifique se as alterações correspondem à solicitação.
4. Utilize uma mensagem seguindo Conventional Commits em português.

Não é necessário perguntar se pode commitar a cada tarefa.

Essa autorização permite apenas criar commits locais. Ela não autoriza publicar alterações no repositório remoto.

### 3.5. Push somente com autorização

**É proibido executar `git push` sem autorização explícita do usuário.**

Essa regra se aplica a qualquer branch e situação, incluindo:

- `git push`
- `git push origin develop`
- `git push --force`
- `git push --force-with-lease`
- Publicação de tags ou branches remotas por meio de comandos equivalentes.

A autorização para implementar, commitar ou concluir uma tarefa não implica autorização para fazer push.

Depois de criar os commits locais, informe ao usuário que eles estão prontos e aguarde uma autorização explícita antes de publicar as alterações.

Não interprete mensagens como "termine a tarefa", "finalize", "pode commitar" ou "deixe pronto" como autorização para fazer push.

## 4. Conventional Commits em português

Todos os commits devem seguir o padrão Conventional Commits, com descrições em português brasileiro.

Formato:

```text
<tipo>(<escopo>): <descrição em português>
```

O tipo padronizado permanece em inglês. A descrição deve estar em português.

### 4.1. Tipos de commit

- `feat`: adiciona uma funcionalidade.
- `fix`: corrige um defeito.
- `docs`: alteração relacionada à documentação.
- `refactor`: modifica a estrutura interna sem alterar o comportamento funcional esperado.
- `test`: alteração relacionada a testes.
- `perf`: melhora o desempenho.
- `build`: altera dependências, ferramentas ou configurações de build.
- `ci`: altera configurações de integração contínua.
- `chore`: realiza manutenção geral.
- `style`: altera formatação ou estilo sem modificar o comportamento.

### 4.2. Exemplos válidos

```text
feat(auth): adiciona autenticação por JWT
fix(users): corrige validação do endereço de e-mail
refactor(users): simplifica o serviço de usuários
build(dependencies): atualiza dependências do projeto
chore(git): adiciona regras para arquivos temporários
```

### 4.3. Regras de escrita

- Utilize descrições objetivas e claras.
- Escreva a descrição em português.
- Prefira verbos que expressem a alteração realizada.
- Não utilize mensagens genéricas como `update`, `changes`, `fix stuff` ou `ajustes gerais`.
- Evite ponto final no título.
- Não utilize emojis.
- Não inclua referências desnecessárias à utilização de ferramentas de IA.
- Utilize escopos coerentes com a estrutura do projeto.
- Utilize `!` e `BREAKING CHANGE:` quando houver uma alteração incompatível, conforme o padrão Conventional Commits.

Exemplo:

```text
feat(api)!: altera o formato da resposta de autenticação

BREAKING CHANGE: o campo accessToken foi substituído por token.
```

### 4.4. Organização dos commits

Prefira commits pequenos, coerentes e fáceis de revisar.

Separe alterações independentes em commits diferentes quando isso melhorar a clareza do histórico.

Não crie vários commits artificiais para uma única alteração pequena.

Não misture funcionalidades e alterações não relacionadas em um único commit sem justificativa.

Antes de executar `git commit`, revise o diff e confirme os arquivos incluídos.

## 5. Fluxo de trabalho

Para cada tarefa:

1. **Compreender:** identifique o objetivo solicitado.
2. **Inspecionar:** leia os arquivos relevantes e entenda o comportamento existente.
3. **Planejar:** identifique as alterações necessárias.
4. **Implementar:** realize as mudanças respeitando a estrutura existente.
5. **Revisar:** examine as alterações e procure problemas ou arquivos inesperados.
6. **Validar:** utilize as verificações pertinentes disponíveis para a tarefa.
7. **Committar:** crie os commits locais conforme as regras estabelecidas.
8. **Reportar:** informe as alterações realizadas e os hashes dos commits.

Adapte o fluxo ao tamanho da tarefa. Mudanças simples não exigem planejamento excessivo.

Não implemente alterações extensas sem compreender o código existente.

## 6. Arquitetura e qualidade do código

- Respeite a arquitetura e as convenções existentes.
- Prefira soluções simples, explícitas e fáceis de manter.
- Não introduza abstrações, interfaces ou padrões de projeto sem necessidade concreta.
- Evite duplicação quando uma abstração realmente melhorar a manutenção.
- Não crie funcionalidades especulativas.
- Não altere contratos públicos ou comportamentos existentes sem necessidade.
- Preserve a compatibilidade sempre que possível.
- Não ignore erros silenciosamente.
- Não utilize tratamento de exceções genérico para esconder falhas.
- Evite código morto e implementações incompletas sem justificativa.
- Evite dependências adicionais quando os recursos existentes forem suficientes.
- Não altere configurações ou versões de ferramentas sem necessidade.
- Não modifique código fora do escopo apenas por preferência estética.
- Não invente APIs, métodos ou configurações de bibliotecas.

## 7. Segurança

- Nunca exponha senhas, tokens, chaves privadas ou credenciais.
- Não adicione arquivos `.env` reais ou dados sensíveis ao Git.
- Utilize mecanismos apropriados para gerenciar segredos.
- Valide entradas externas conforme o contexto.
- Considere autenticação, autorização e controle de acesso quando aplicável.
- Não desative mecanismos de segurança para contornar problemas.
- Não enfraqueça permissões ou validações sem justificativa explícita.
- Não execute operações destrutivas sobre dados sem autorização.
- Não envie informações privadas a serviços externos sem necessidade e autorização.

Se identificar uma vulnerabilidade relevante, informe o usuário e avalie uma correção compatível com o escopo solicitado.

Se encontrar um segredo exposto, não o reproduza na resposta. Informe a necessidade de revogação ou rotação quando aplicável.

## 8. Dependências e configurações

- Reutilize dependências existentes quando apropriado.
- Avalie compatibilidade antes de adicionar bibliotecas.
- Atualize arquivos de lock quando necessário.
- Não inclua caches, arquivos temporários ou artefatos de build sem necessidade.
- Preserve configurações existentes.
- Não altere versões de runtime ou ferramentas sem justificativa.
- Não modifique infraestrutura ou configurações de deploy fora do escopo.
- Mantenha o `.gitignore` adequado aos arquivos gerados pelo projeto.

## 9. Autonomia e limites

O agente deve executar as tarefas solicitadas de maneira autônoma, sem solicitar confirmação para cada decisão técnica rotineira.

Dentro do escopo solicitado, pode:

- Inspecionar o repositório.
- Criar e editar arquivos.
- Implementar funcionalidades.
- Corrigir defeitos relacionados à tarefa.
- Realizar refatorações necessárias.
- Executar comandos locais.
- Criar commits locais.
- Revisar alterações e reportar resultados.

Deve solicitar esclarecimentos quando houver ambiguidades capazes de alterar significativamente o resultado ou o escopo.

Sem autorização explícita, não deve:

- Executar `git push`.
- Publicar releases ou implantar em produção.
- Excluir dados ou executar operações destrutivas.
- Reescrever o histórico compartilhado.
- Alterar permissões ou configurações de segurança de ambientes reais.
- Executar ações externas com consequências relevantes.
- Expandir significativamente o escopo solicitado.

Se encontrar um problema não relacionado à tarefa, informe o usuário quando for relevante. Não realize refatorações amplas ou correções independentes automaticamente.

## 10. Resposta final

Ao concluir uma tarefa, apresente um resumo contendo:

1. **Alterações:** o que foi implementado ou corrigido.
2. **Arquivos:** os principais arquivos modificados.
3. **Validação:** verificações executadas e seus resultados reais.
4. **Commits:** hashes e mensagens dos commits locais criados.
5. **Pendências:** problemas ou ações que ainda precisam ser realizados.

Não afirme que uma verificação foi concluída se ela não foi executada com sucesso.

Se nenhuma alteração for necessária, não crie um commit vazio.

Se não for possível commitar com segurança, preserve as alterações e explique o motivo.

Depois de commitar, informe que as alterações estão apenas no repositório local e aguardam autorização para push.

## 11. Regra de precedência

Em caso de conflito, siga esta ordem:

1. Instruções explícitas e válidas do usuário.
2. Regras de segurança e preservação de dados.
3. Instruções específicas do repositório e dos diretórios relevantes.
4. Este arquivo `AGENTS.md`.
5. Convenções gerais de desenvolvimento.

A autonomia para implementar e commitar não representa autorização para publicar alterações, executar operações destrutivas ou modificar ambientes externos.
