# Survival of the Damned

Jogo de sobrevivência em primeira pessoa, em desenvolvimento na Godot. Você começa numa jangada danificada, recolhe recursos no mar e nas ilhas, fabrica ferramentas e explora cavernas e naufrágios antes de descer às águas profundas.

![Praia com palmeiras, rochas e vegetação no jogo](docs/imagens/ilha.jpg)

## Como jogar

1. Baixe a edição **Standard** da [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/).
2. Clone o repositório:

   ```bash
   git clone https://github.com/AlessandroAlves97/SurvivaloftheDamned.git
   ```

3. No gerenciador de projetos da Godot, escolha **Importar** e selecione `project.godot` na pasta clonada.
4. Abra o projeto e pressione **F5** para iniciar a partida.

### Primeira expedição

- Recolha madeira flutuante com **E**. Para voltar à jangada, olhe para uma borda livre e nade em direção a ela pela superfície. A subida é automática quando você chega perto.
- A primeira ilhota fica à frente e à direita do ponto inicial. Nade até a praia, caminhe em terra e use **E** nas plantas altas e nas pedras soltas. O capim rasteiro é decorativo.
- Na aba **Criação**, fabrique o machado com **2 madeiras, 2 fibras e 1 pedra**. Equipe-o na barra rápida e use o clique esquerdo de perto. Três golpes derrubam uma árvore, rendem 4 ou 6 madeiras e deixam um toco.
- Conserte o mastro com **8 madeiras** usando **E**. Use **E** novamente para abrir ou recolher a vela. Com o remo equipado, reme pelas laterais do convés para ganhar impulso e virar. O timão facilita o controle da direção com a jangada em movimento.

## Exploração e sobrevivência

- **Ilhas.** São seis, de uma ilhota do tamanho da jangada a ilhas com cerca de 140 m de largura. Há praias para desembarcar, bosques de palmeiras e árvores de copa baixa, rochas e plantas coletáveis.
- **Fundo marinho.** O terreno é carregado em trechos conforme você se desloca. Explore o Bosque das Algas, as quatro grutas, as Costelas do Naufrágio, a Caldeira Submersa e a Fenda das Lanternas, que passa de 110 m de profundidade.
- **Vida marinha.** Corais e cardumes aparecem conforme o terreno carrega. Quatro tipos de peixe ocupam diferentes faixas de profundidade, do peixe de recife ao peixe-lanterna. Os tubarões patrulham o mar e podem iniciar uma caçada após provocação ou pelo temporizador de 10 minutos de partida.
- **Condições de mergulho.** O HUD mostra vida, oxigênio, fome, sede e profundidade. O oxigênio diminui enquanto a cabeça está submersa e se recupera na superfície. O ciclo tem 20 minutos de dia e 20 de noite, com luz da lua e visibilidade que diminui conforme a profundidade.
- **Morte e renascimento.** A tela de morte mostra a causa. Pressione **Espaço** para voltar à jangada. Ao renascer, você perde os itens que carregava.

![Peixes-lanterna nas águas profundas](docs/imagens/profundezas.jpg)

## Inventário e baús

O inventário, a aba Criação e a barra rápida mostram os itens por ícones. Passe o cursor sobre um ícone para ver os detalhes. Arraste um item até a barra rápida ou selecione-o no inventário e pressione **1–6**. Para liberar um slot da barra, arraste o ícone de volta.

O baú inicial guarda **25 unidades** e o fabricado guarda **50 unidades**, somando todos os tipos de item. Use **E** para abrir. Arraste uma pilha para a outra coluna ou dê dois cliques para transferi-la. Os botões também permitem mover uma unidade. Quando o espaço acaba, as unidades excedentes ficam na origem.

Com o machado equipado, três golpes quebram o baú inicial da jangada e devolvem seus itens ao inventário.

### Receitas

| Item | Ingredientes | Uso |
| --- | --- | --- |
| Machado de pedra | 2 madeiras, 2 fibras, 1 pedra | Derrubar árvores e quebrar o baú inicial |
| Remo | 4 madeiras | Avançar, dar ré e virar pelas laterais do convés |
| Baú de armazenamento | 6 madeiras | Posicionar no convés e guardar até 50 unidades |
| Garrafa de água | 2 madeiras | Recuperar 40% da hidratação e 5% da vida |
| Vara de pesca | 3 madeiras, 1 peixe | Pescar na superfície com **G** |
| Leme com timão | 6 madeiras | Instalar na popa para conduzir a jangada |

## Controles

| Entrada | Ação |
| --- | --- |
| **WASD** ou **setas** | Caminhar ou nadar |
| **Mouse** | Olhar e mirar |
| **Shift** | Correr ou nadar mais rápido |
| **Espaço** | Pular, subir na água ou renascer |
| **Ctrl** ou **C** | Mergulhar |
| **E** | Coletar, abrir baús, interagir com o mastro ou assumir e soltar o timão |
| **A/D** no timão | Virar a jangada em movimento |
| **Tab**, **I** ou **B** | Abrir o inventário ou fechar o menu de itens aberto |
| **1–6** | Selecionar um slot da barra rápida ou atribuir o item selecionado |
| **Clique esquerdo** | Usar o item equipado, posicionar um baú ou instalar o leme no suporte |
| **Segurar clique esquerdo/direito** com o remo | Remar para frente ou dar ré na lateral da jangada |
| **F** ou clique com um peixe equipado | Comer o peixe. Também é possível usar o botão direito no peixe dentro do inventário |
| **G** | Beber a garrafa equipada, pescar com a vara equipada na superfície ou beber água salgada de mãos vazias quando submerso |
| **Esc** | Fechar o menu aberto ou pausar. Na pausa, ajuste a sensibilidade e o campo de visão |

## Desenvolvimento

O projeto usa GDScript, o renderizador Compatibility e a física Jolt. Veja o [guia de desenvolvimento](docs/desenvolvimento.md) para localizar os sistemas, importar o projeto em um clone limpo e testar as mecânicas principais.
