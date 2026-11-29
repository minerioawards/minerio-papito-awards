# Minério Papito Awards 2026

Site estático responsivo, sem dependências de build.

## Testar
Abra index.html ou execute `python -m http.server 8000` nesta pasta e acesse http://localhost:8000. Sem banco, usa localStorage (somente demonstração). O catálogo contém 21 categorias TGA e 11 Papito, conforme NOMEAÇÕES.txt. O slideshow percorre as 11 artes a cada 7 segundos; ajuste slideshowInterval (milissegundos) em config.js.

## Configurar categorias
Edite config.js. Dentro de elections.tga.categories ou elections.papito.categories, coloque objetos como:

```js
categories: [
 {id:'goty', title:'Jogo do ano', options:['Jogo A','Jogo B']},
 {id:'audio', title:'Melhor áudio', options:['Jogo C','Jogo D']}
]
```
Use IDs únicos por votação e não altere IDs/opções após receber votos. Para cadastrar o gabarito TGA, edite `winners: {goty:'Jogo A', audio:'Jogo D'}`. Use o texto exato das opções. `closed: {tga:true,papito:true}` fecha as telas de votação (não bloqueia chamadas diretas à API).

## Banco compartilhado
1. Crie um projeto em https://supabase.com.
2. Abra SQL Editor, cole supabase.sql e execute uma vez.
3. Nas configurações/API do projeto copie Project URL e a chave pública anon (JWT legado). Nunca use service_role ou chave secreta.
4. Preencha supabaseUrl e supabaseKey em config.js.
5. Teste em dois navegadores. Para excluir votos de teste, use Table Editor > ballots.

Sem autenticação, qualquer pessoa com acesso ao site/API pode ler votos e se passar por um integrante. A restrição única impede segundo voto por integrante/premiação, mas não comprova identidade. Status de participação é público; respostas são liberadas pelo relógio do banco via RPC. A API não valida o catálogo de categorias nem o encerramento; para um grupo de confiança isso é uma simplificação deliberada. Para impedir inserções após o evento, execute `revoke insert on public.ballots from anon;` e `revoke insert(member,election,answers) on public.ballots from anon;` no SQL Editor. Não publique fotos sem autorização dos integrantes.

## GitHub Pages
Crie um repositório, envie o conteúdo desta pasta (index.html na raiz), incluindo assets, config.js, style.css, app.js. Em Settings > Pages, escolha Deploy from a branch, main, / (root), Save. O endereço será exibido pelo GitHub. Não é necessário npm. Atualize config.js pelo GitHub sempre que quiser alterar categorias ou gabarito.

## Arquivos
- index.html: estrutura
- style.css: identidade visual
- app.js: navegação, votação, histórico, ranking
- config.js: configuração e catálogo
- supabase.sql: banco e permissões
- assets: 11 artes e seis fotos convertidas para WebP, logo recortada

## Revelações V3
TGA: 10/12 às 22h; Papito: 10/12 às 22h30 até 11/12 às 00h30 (Brasília). A tela atualiza a cada 10 segundos. Se já criou o banco na versão anterior, execute migration-v3.sql; para banco novo use supabase.sql. Alterações de horário ou novas categorias Papito devem ser feitas em config.js e na função SQL da migração (execute novamente). Categorias sem horário permanecem bloqueadas. No modo local, o bloqueio é apenas visual e usa o relógio do dispositivo. O gabarito TGA em config.js é público; cadastre vencedores conforme anunciados. Encerre as votações antes das revelações, inclusive revogando INSERT no banco se desejar impedir votos tardios.

## V4 — Administração do TGA
Substitui o gabarito em config.js pelo painel admin.html. Banco novo: execute supabase.sql. Banco V3 existente: execute migration-v4.sql. No Supabase Authentication > Users, crie seu usuário com e-mail e senha e copie seu UUID. No SQL Editor execute `insert into public.mpa_admins(user_id) values ('SEU-UUID');`. Desative cadastro público se não precisar dele. Abra /admin.html no site, entre e selecione vencedores. Salvar rascunho mantém o ranking oculto; publicar exige 21 vencedores e libera o ranking manualmente após 22h. A previsão de 01h não é um gatilho automático. Para corrigir depois, publique novamente ou salve rascunho para ocultar. A sessão fica em memória; se expirar, entre novamente. Não use chaves secretas no config.js. O modo local é apenas demonstração. V4 fecha ambas as votações às 22h de 10/12 (também no banco) para evitar palpites tardios. Se alterar o catálogo TGA, atualize também o catálogo e a quantidade na função SQL mpa_tga_save.
