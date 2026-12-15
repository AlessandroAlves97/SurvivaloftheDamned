# Survival of the Damned

Jogo de sobrevivência em primeira pessoa, em desenvolvimento na Godot. Após um naufrágio, você se encontra numa jangada feita com restos do navio. Seu relógio de pulso ainda funciona. Recolha recursos no mar e nas ilhas, fabrique ferramentas e explore cavernas e naufrágios antes de descer às águas profundas.

![Praia com palmeiras e baú de náufrago](docs/imagens/acampamento.jpg)

## Como jogar

1. Baixe a edição **Standard** da [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/).
2. Clone o repositório:

   ```bash
   git clone https://github.com/AlessandroAlves97/SurvivaloftheDamned.git
   ```

3. No gerenciador de projetos da Godot, escolha **Importar** e selecione `project.godot` na pasta clonada.
4. Abra o projeto e pressione **F5** para iniciar a partida.

### Salvar e retomar

Pressione **Esc → Salvar partida** antes de sair. Há um espaço de salvamento manual. Ao abrir o jogo de novo, use **Esc → Carregar partida** e confirme. Iniciar uma nova sessão preserva a gravação até você confirmar sua substituição. Se o arquivo principal estiver danificado, o jogo tenta ler a cópia anterior.

![Salvar e carregar no menu de pausa](docs/imagens/salvamento.jpg)

Você retoma a viagem com sua posição, atributos, mochila, barra rápida, horário, carta náutica e marcas. A jangada conserva as ampliações, a vela, o timão e as construções, inclusive peixes na fogueira. Baús saqueados ou destruídos, árvores, frutas, pedras e plantações mantêm seu estado. Os cardumes são gerados novamente. Se estiver subindo na jangada, termine de subir para salvar.

### Primeira expedição

![Jangada inicial com o mastro quebrado e a vela rasgada](docs/imagens/jangada-inicial.jpg)

- Recolha madeira flutuante com **E**. Para voltar à jangada, olhe para uma borda livre e nade em direção a ela pela superfície. A subida é automática quando você chega perto de um ponto livre. O barril perto da popa rende **1 madeira e 1 fibra** uma vez por partida.
- A primeira ilhota fica à frente e à direita do ponto inicial. Nade até a praia, caminhe em terra e use **E** nas plantas altas e nas pedras soltas. O capim rasteiro é decorativo.
- Na aba **Criação**, fabrique o machado com **2 madeiras, 2 fibras e 1 pedra**. Equipe-o na barra rápida e use o clique esquerdo no tronco. Árvores maiores exigem mais golpes e dão mais madeira. Ao cair, a árvore deixa um toco.
- A **picareta de pedra** custa **3 madeiras, 2 fibras e 2 pedras**. Use o clique esquerdo nas rochas para arrancar lascas e reduzi-las até quebrar. As maiores exigem mais trabalho e rendem mais pedras.
- Conserte o mastro com **8 madeiras** usando **E**. Use **E** novamente para abrir ou recolher a vela. Com o remo equipado, reme pelas laterais do convés para ganhar impulso e virar. O timão facilita o controle da direção com a jangada em movimento.
- Fabrique módulos de convés, equipe na barra rápida e mire na água junto a uma borda livre. Clique quando a prévia ficar verde. Cada módulo acrescenta uma superfície de **2,1 × 2,1 m**.
- Coloque a cama e a fogueira em áreas livres do convés. Use **E** na cama à noite para dormir até o amanhecer e recuperar até 30 pontos de vida.
- Use **E** na fogueira com duas pedras no inventário para acendê-la. As pedras são reutilizáveis. A fogueira dura quatro minutos e pede uma madeira para reacender. Com a fogueira acesa, use **E** para colocar um peixe cru e, depois de cinco segundos, use **E** novamente para recolher o peixe assado.
- Ataque com o clique esquerdo. A adaga causa 40 pontos de dano de perto e a lança causa 24 a uma distância maior. Com a lança equipada, use o clique direito para arremessar e **E** para recolhê-la depois da queda.

### Jangada e equipamentos

![Jangada com vela aberta, cama, timão, baús e fogueira](docs/imagens/jangada-equipada.jpg)

O convés inicial mede **4,2 × 4,2 m**. As tábuas do navio têm pontas lascadas e emendas irregulares. Os módulos que você constrói ficam mais alinhados. Ao mirar perto do centro de um módulo, a cama se ajusta à borda livre. A [cama improvisada](docs/imagens/cama.jpg) tem uma esteira de fibras sobre um estrado baixo, com um rolo de pano na cabeceira. Ao ampliar o convés, as amarras acompanham a nova borda. Antes de construir, confira a [prévia do objeto](docs/imagens/posicionamento.jpg). O verde indica espaço livre e o vermelho, um impedimento.

Para instalar o [timão](docs/imagens/timao.jpg), equipe-o e mire no pequeno suporte de madeira no lado direito da popa. Clique com o botão esquerdo. Fique entre a roda e a borda traseira da jangada, olhe para a roda e pressione **E**. A [posição de pilotagem](docs/imagens/pilotagem.jpg) deixa o mastro à esquerda. Use **A/D** para virar com a jangada em movimento e **E** para soltar a roda.

Veja os [24 ícones do inventário](docs/imagens/itens.jpg), o [machado](docs/imagens/machado.jpg), a [picareta](docs/imagens/picareta.jpg), a [garrafa de madeira](docs/imagens/garrafa.jpg) e o [peixe dourado na fogueira](docs/imagens/fogueira.jpg).

### Pesca com vara

Fabrique a vara com **3 madeiras e 1 peixe**. Equipe-a, mire em água livre e pressione **G**. Observe a boia. Quando ela afundar e aparecer **Puxe agora!**, aperte **G** novamente em até 1,65 segundo. A espera é menor à noite. Você pode pescar na jangada, na margem ou nadando na superfície.

Recolher cedo, trocar de item, abrir a mochila, mergulhar ou se afastar demais encerra a tentativa. A vara continua com você. A pausa congela o tempo da fisgada.

![Vara, linha e boia durante a pesca no convés](docs/imagens/pesca.jpg)

## Exploração e sobrevivência

### Carta náutica

Pressione **M** para consultar a carta, inclusive no timão. Mesmo com o mapa fechado, você registra o mar e a terra num raio de aproximadamente **26 m**. Os tons de azul indicam a profundidade. A areia delimita a costa e o verde mostra o interior das ilhas. O restante do pergaminho fica em branco.

![Carta náutica após um percurso de teste, com ilhas parcialmente exploradas](docs/imagens/carta-nautica.jpg)

O ponto vermelho indica sua posição. Com uma bússola na mochila, ele também mostra a direção em que você olha. O norte fica no alto da carta. Uma âncora indica a jangada quando ela está em águas conhecidas e separada do seu marcador.

Arraste com o botão esquerdo para navegar pelo mapa e use a roda para ajustar o zoom. Clique com o botão direito em uma área visitada para marcar um **X**. Clique nele de novo para apagar. **Espaço** volta a acompanhar você. **M** ou **Esc** fecha a carta. A partida continua enquanto você consulta o mapa.

A carta e as marcas permanecem após renascer e fazem parte da gravação. Uma nova partida começa com a carta em branco.

### Instrumentos e ambiente

![Relógio e bússola a bordo da jangada](docs/imagens/navegacao.jpg)

- **Relógio de pulso.** Segure **T** para erguer o braço esquerdo. Os ponteiros e a janela de 24 horas acompanham o ciclo do jogo. Você pode consultar o relógio ao mergulhar e ao conduzir a jangada. A remada para enquanto você olha as horas.
- **Bússola náutica.** Procure as bandeirolas laranja nos acampamentos abandonados de cinco ilhas. Abra o [baú de náufrago](docs/imagens/bau-naufrago.jpg) com **E**, transfira a bússola para a mochila e equipe-a na barra rápida. A ponta vermelha indica o norte. Leia o rumo na marca fixa na parte de cima do aro. Se quiser usá-la no timão, equipe-a antes de assumir o controle. A bússola não tem receita de fabricação.
- **Ilhas.** São seis, de uma ilhota do tamanho da jangada a ilhas com cerca de 140 m de largura. As ilhotas são arenosas. As ilhas maiores têm praias de areia, interior gramado, florestas de palmeiras e árvores de copa larga, plantas coletáveis e rochas mineráveis.
- **Fundo marinho.** O terreno é carregado em trechos conforme você se desloca. Explore o Bosque das Algas, as quatro grutas, as Costelas do Naufrágio, a Caldeira Submersa e a Fenda das Lanternas, que passa de 110 m de profundidade.
- **Vida marinha.** Corais e cardumes aparecem conforme o terreno carrega. Quatro tipos de peixe ocupam diferentes faixas de profundidade, do peixe de recife ao [peixe-lanterna](docs/imagens/peixe-lanterna-blender.jpg). Procure a isca azul em águas profundas, a partir dos 48 m. Os tubarões patrulham o mar e podem iniciar uma caçada após provocação ou pelo temporizador de 10 minutos de partida.
- **Condições de mergulho.** O HUD mostra vida, oxigênio, fome, sede e profundidade. O oxigênio diminui enquanto a cabeça está submersa e se recupera na superfície. O ciclo tem 20 minutos de dia e 20 de noite, com luz da lua e visibilidade que diminui conforme a profundidade.
- **Morte e renascimento.** A tela de morte mostra a causa. Pressione **Espaço** para voltar à jangada. Ao renascer, você conserva o relógio e perde o conteúdo da mochila, inclusive a bússola se a estiver carregando.

[Arco de pedra no recife](docs/imagens/arco.jpg) · [Tubarão-branco](docs/imagens/tubarao.jpg) · [Navegação à noite](docs/imagens/noite.jpg) · [Quatro espécies na versão anterior](docs/imagens/especies.jpg)

![Peixe-recife, peixe-leque, peixe-prateado e peixe-lanterna no Godot](docs/imagens/galeria-peixes.jpg)

Para comparar os modelos em movimento, abra [`anglerfish_comparison.tscn`](scenes/creatures/anglerfish_comparison.tscn) no Godot e pressione **F6**. A cena abre no peixe-recife. Use **←** para ver a [comparação do peixe-lanterna](docs/imagens/peixe-lanterna-comparacao.jpg) e **← / →** para percorrer as espécies. Use **1** para ver o original, **2** para o modelo do Blender, **3** para comparar os dois e **4** para reunir as quatro espécies. A galeria ajusta a escala de cada peixe para facilitar a visualização.

Arraste para girar, use a roda do mouse para aproximar, **Espaço** para pausar o nado e **L** para observar a isca no escuro.

## Frutas e plantio

Ao explorar o [litoral](docs/imagens/litoral.jpg), procure as plantas com flores amarelas e alaranjadas para colher fibras. A grama rasteira é decorativa.

Procure [o coqueiro da primeira ilhota](docs/imagens/coqueiro.jpg). Nas ilhas maiores, procure também bananeiras e macieiras. Mire diretamente na fruta e pressione **E**. Cada cacho rende **3 bananas**. Coco e maçã rendem uma unidade por coleta. Os outros frutos permanecem na árvore. Após **10 minutos** de jogo desde a última colheita, os frutos voltam se a árvore continuar em pé.

![Colheita de um cacho de bananas](docs/imagens/colheita.jpg)

O primeiro golpe de machado solta um fruto ou cacho disponível. Ao derrubar a árvore, cai apenas o que restou. Recolha as frutas do chão com **E** em até cinco minutos. Para comer, use o botão direito sobre o alimento no inventário ou na barra rápida com o inventário aberto. Você também pode equipar a fruta ou o peixe e pressionar **F**. O personagem leva uma unidade à boca e só a consome na mordida.

| Fruta | Saciedade | Hidratação | Após comer |
| --- | ---: | ---: | --- |
| Coco | +18 | +28 | Broto de coqueiro |
| Banana | +26 | +5 | Muda de bananeira |
| Maçã | +20 | +12 | Semente de maçã |

Coloque a semente, o broto ou a muda na barra rápida. Em terra firme, mire em solo seco e livre a dois ou três passos de distância e use o **clique esquerdo**. Se o terreno estiver ocupado ou inclinado demais, você mantém o item. A árvore leva **2 minutos** para crescer. Depois de cortar uma árvore que você plantou, replante onde preferir.

![Bananeira e macieira na floresta](docs/imagens/frutiferas.jpg)

Os recursos silvestres voltam em outro ponto livre da mesma ilha. Pedras soltas e fibras levam **5 minutos**, rochas mineradas **10 minutos** e árvores derrubadas **15 minutos**. O tempo conta durante a partida, mesmo longe da ilha. Quando uma área volta a carregar, o jogo verifica o espaço disponível. Se houver uma construção no local, ele procura outro ponto ou tenta novamente mais tarde.

## Inventário e baús

Ao coletar itens no mundo ou retirar algo de um baú, você preenche o primeiro espaço livre da barra rápida. Itens repetidos se somam à mesma pilha. Quando as seis posições estão ocupadas, novas pilhas vão para a mochila. Itens fabricados e sementes obtidas ao comer vão para a mochila. A criação e a transferência para baús usam o total que você carrega.

O inventário, a aba Criação e a barra rápida mostram os itens por ícones. Passe o cursor sobre um ícone para ver os detalhes. Arraste um item até a barra rápida ou selecione-o no inventário e pressione **1–6**. Para liberar um slot da barra, arraste o ícone de volta.

O baú inicial e os baús de náufrago guardam **25 unidades** cada. O fabricado guarda **50 unidades**, somando todos os tipos de item. Use **E** para abrir. Arraste uma pilha para a outra coluna ou dê dois cliques para transferi-la. Os botões também permitem mover uma unidade. Quando o espaço acaba, as unidades excedentes ficam na origem.

Com o machado equipado, você pode quebrar baús e recuperar o conteúdo no inventário. O baú inicial cede antes do baú de armazenamento.

### Comparação dos baús

![Baú do Tripo à esquerda e alternativa do Blender à direita](docs/imagens/baus-comparacao.jpg)

A partida começa com o [baú do Tripo](docs/imagens/bau-tripo-conves.jpg). Veja a [alternativa do Blender no mesmo lugar](docs/imagens/bau-blender-conves.jpg) ou abra [chest_comparison.tscn](scenes/structures/chest_comparison.tscn) e pressione **F6**. Arraste para girar, use a roda para aproximar, **1** ou **2** para isolar cada modelo e **3** para comparar. **L** alterna a iluminação e **R** restaura a vista. A comparação é independente da partida.

### Receitas

| Item | Ingredientes | Uso |
| --- | --- | --- |
| Machado de pedra | 2 madeiras, 2 fibras, 1 pedra | Derrubar árvores e quebrar baús |
| Picareta de pedra | 3 madeiras, 2 fibras, 2 pedras | Minerar rochas |
| Módulo de convés | 5 madeiras, 1 fibra | Ampliar a jangada |
| Cama de fibras | 5 madeiras, 4 fibras | Dormir e recuperar vida |
| Fogueira | 4 madeiras | Assar peixe |
| Adaga de pedra | 1 madeira, 1 fibra, 2 pedras | Golpear de perto com mais dano |
| Lança de pedra | 3 madeiras, 2 fibras, 1 pedra | Estocar de mais longe ou arremessar |
| Remo | 4 madeiras | Avançar, dar ré e virar pelas laterais do convés |
| Baú de armazenamento | 6 madeiras | Posicionar no convés e guardar até 50 unidades |
| Garrafa de água | 2 madeiras | Recuperar 40% da hidratação e 5% da vida |
| Vara de pesca | 3 madeiras, 1 peixe | Lançar e puxar a linha com **G** |
| Leme com timão | 6 madeiras | Instalar na popa para conduzir a jangada |

## Controles

Em **Esc → Opções → Atalhos**, clique no botão de uma ação e pressione a nova tecla ou um botão do mouse. Se o atalho já estiver em uso, repita a entrada para trocar as duas ações. **Esc** cancela a edição. Os botões alternativos, como as setas ou o teclado numérico, também podem ser alterados.

Na linha **Correr / nadar rápido**, clique no botão dourado para alternar entre **Segurar** (padrão) e **Pressionar**. No segundo modo, um toque ativa a corrida e outro desativa. Abrir um menu ou tirar o foco da janela interrompe a corrida. As preferências ficam em `user://controles.cfg` e valem para todas as partidas. **Restaurar atalhos padrão** também volta ao modo **Segurar**.

A tabela mostra os comandos originais.

| Entrada | Ação |
| --- | --- |
| **WASD** ou **setas** | Caminhar ou nadar |
| **Mouse** | Olhar e mirar |
| **M** | Abrir ou fechar a carta náutica |
| **Segurar T** | Consultar o relógio de pulso |
| Segurar **Shift** em movimento | Correr ou nadar mais rápido com braçadas alternadas |
| **Espaço** | Pular, subir na água ou renascer |
| Segurar **Ctrl** ou **C** | Agachar em terra ou na jangada e mergulhar na água. Sob um teto baixo, o personagem espera até ter espaço para levantar |
| **E** | Coletar, interagir com objetos da jangada e recolher a lança |
| **A/D** no timão | Virar a jangada em movimento |
| **Tab**, **I** ou **B** | Abrir o inventário ou fechar o menu de itens aberto |
| **1–6** | Selecionar um slot da barra rápida ou atribuir o item selecionado |
| Clique esquerdo com as mãos vazias | Dar um soco de curto alcance. Atingir madeira custa 2% da vida máxima, troncos 3%, pedras soltas 4% e rochas 5% |
| **Clique esquerdo** | Usar a ferramenta ou arma equipada, posicionar uma estrutura ou instalar o leme no suporte |
| **Clique direito** com a lança | Arremessar a lança |
| **Segurar clique esquerdo/direito** com o remo | Remar para frente ou dar ré na lateral da jangada |
| **F** ou clique com peixe ou fruta na mão | Comer. Na mochila, use o botão direito sobre o alimento |
| Clique esquerdo com semente, broto ou muda | Plantar no solo de uma ilha |
| **G** | Beber a garrafa equipada, pescar com a vara equipada na superfície ou beber água salgada de mãos vazias quando submerso |
| **Esc** | Fechar o menu aberto ou pausar. Na pausa, salve ou carregue a partida e ajuste as opções |

Na pausa, as ondas, o vento nas árvores, as chamas e a respiração continuam animados. O relógio, o combate, a sobrevivência e o cozimento ficam parados até você continuar.

### Desempenho

Em **Esc → Opções**, escolha a qualidade gráfica da partida. O modo **Completo** usa a resolução nativa. **Equilibrado** desenha o mundo em 75% da resolução por eixo e **Leve** usa 60% e desliga as sombras do sol e da lua. Os menus e o HUD preservam a resolução original.

## Desenvolvimento

O projeto usa GDScript, o renderizador Compatibility e a física Jolt. Veja o [guia de desenvolvimento](docs/desenvolvimento.md) para localizar os sistemas, importar o projeto em um clone limpo e testar as mecânicas principais.
