# Oscar Natalino 2026 — projeto para publicação

## O que está incluído
- `index.html`: votação pública, com nome, categorias, indicados, revisão e confirmação.
- `admin.html`: painel privado para consultar total de votos, contagem por indicado e participantes.
- `style.css`: identidade visual natalina em vermelho, dourado e tons escuros.
- `config.js`: configuração pública do Supabase.
- `supabase/schema.sql`: tabelas, políticas de acesso, função segura de registro e dados de demonstração.

## 1. Criar o banco no Supabase
1. Crie um projeto em https://supabase.com/ (plano gratuito pode atender a uma votação pequena).
2. Abra **SQL Editor** e execute todo o conteúdo de `supabase/schema.sql`.
3. Em **Project Settings > API**, copie a Project URL e a chave `publishable` (ou `anon` legado).
4. Cole esses valores em `config.js`.
   - Nunca use a chave `service_role` no site ou em arquivos públicos.

## 2. Preparar o administrador
1. No Supabase, abra **Authentication > Users** e crie o usuário administrador com e-mail e senha.
2. Copie o UUID desse usuário.
3. No SQL Editor, execute:
   `insert into public.oscar_admins(user_id) values ('COLE-O-UUID-AQUI');`
4. O painel ficará disponível em `/admin.html`, com login do Supabase Auth.

## 3. Personalizar categorias, indicados e fotos
No **Table Editor** do Supabase:
- Edite `categories`: nome, descrição, ordem e campo `active`.
- Edite `nominees`: nome, categoria, ordem e `photo_url`.
- Para fotos, primeiro envie as imagens para um bucket público do Supabase Storage ou use URLs públicas confiáveis; depois cole a URL em `photo_url`.
- Mantenha pelo menos um indicado ativo por categoria.

O SQL cria quatro categorias e três indicados genéricos em cada uma. Substitua os exemplos antes de divulgar.

## 4. Publicar na Vercel
1. Crie uma conta em https://vercel.com/.
2. Crie um repositório GitHub e envie todos os arquivos desta pasta (mantenha a pasta `supabase`).
3. Na Vercel, escolha **Add New > Project**, importe o repositório e publique como projeto estático. Não é necessário build command; a pasta raiz é a raiz do projeto.
4. Após a publicação, a Vercel fornecerá um endereço `*.vercel.app`. Compartilhe esse endereço no WhatsApp.

## 5. Testes antes de divulgar
- Faça uma votação de teste com um nome fictício.
- Abra o site em outro navegador/dispositivo e confira se os votos aparecem no painel.
- Tente votar novamente com o mesmo nome: o banco deve rejeitar.
- Entre em `/admin.html` e confirme que uma conta não autorizada não consegue consultar os resultados.
- Apague os votos de teste no Table Editor antes da votação real (tabelas `ballot_choices` e `ballots`).

## Limitação importante da identificação por nome
A regra impede o mesmo nome normalizado de registrar mais de uma votação (ignora maiúsculas/minúsculas e espaços extras). Porém, não verifica a identidade real: alguém pode digitar o nome de outra pessoa. Para controle de identidade mais forte, use códigos individuais ou autenticação.

## Privacidade e administração
O site público não recebe permissão para ler os votos. A gravação é feita por uma função SQL que valida as escolhas. Somente usuários cujo UUID esteja em `oscar_admins` podem consultar os votos pelo painel. Não compartilhe a senha do administrador.
