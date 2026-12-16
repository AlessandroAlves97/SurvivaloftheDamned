# Guia de desenvolvimento

## Ambiente local

Use a edição Standard da Godot 4.7.2 e abra `project.godot`. **F5** abre [`main_menu.tscn`](../scenes/ui/main_menu.tscn). Para testar o mundo diretamente, abra [`main_world.tscn`](../scenes/world/main_world.tscn) e pressione **F6**. O projeto usa GDScript, o renderizador Compatibility e a física Jolt. O jogo usa os modelos e as texturas incluídos em `assets/`.

Ao executar pela linha de comando a partir da raiz, use o caminho do binário da Godot ou o comando `godot` se ele estiver no PATH. No Windows, prefira a edição do executável com sufixo `_console.exe` para ver o log.

```bash
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --quit-after 280
```

O primeiro comando importa os recursos de um clone limpo. O projeto usa `editor/import/use_multiple_threads=false` para evitar um encerramento intermitente da Godot 4.7.2 no Windows durante a primeira importação das fontes e do áudio do menu. Essa opção só afeta a importação no editor. O segundo percorre a abertura e encerra após 280 quadros. Para verificar shaders e interação, rode também pelo editor com **F5**.

Versione as cenas, scripts, recursos de origem e os arquivos `.uid` e `.import` associados. O cache local `.godot/` é recriado na importação.

## Testes de integração

Após a importação, execute na raiz do projeto com Godot 4.7.2. Os testes dispensam plugins.

```bash
godot --headless --path . --fixed-fps 60 --script res://tests/test_expedition.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_inventory.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_navigation.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_harvest.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_nautical_art.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_first_person_arms.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_chart.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_voyage.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_player_motion.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_controls.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_main_menu.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_voyage_slots.gd
```

O primeiro cobre o barril, o ciclo de luz, os pontos de embarque e renascimento, a pesca, a pausa e as opções gráficas. O segundo simula teclado e mouse para validar inventário, barra rápida, receitas, consumo e perda de itens. O terceiro confere o relógio, os rumos da bússola, o saque e a persistência dos baús entre visitas, além das malhas marinhas e da escala do tubarão. O quarto exercita queda e consumo de frutas, plantio, recarga de terreno, bloqueio por construções e renovação em outro trecho da ilha. O quinto valida os ícones, os baús, as prévias de construção, as bordas da jangada, a vela, o timão e a cena de comparação. O sexto verifica a articulação das mãos, a distância entre os dedos durante o nado, o apoio ao subir, a pegada do remo e da vara e a volta ao repouso. O sétimo cobre a carta, as marcas, os controles, a troca de regiões e o encaixe da cama no convés reduzido. O oitavo testa espaços vazios, soco, colheita por mira, restauração do mundo, pilotagem e recuperação da gravação anterior em um arquivo exclusivo para teste. O nono testa a pausa visual, a altura sob obstáculos, a corrida, o nado rápido, a distribuição das pilhas e o consumo na hora da mordida. Também confere o alinhamento do punho e a orientação da palma com cada fruta.

O décimo testa a captura de teclas e botões do mouse, os dois modos de corrida em terra e na água, a perda de foco, as trocas de atalhos, as dicas e a persistência em um arquivo temporário. O teste do menu principal simula teclado e mouse, alterna entre as cenas, guarda preferências e recupera uma viagem pela cópia de segurança. O teste de múltiplas viagens confere a importação, o salvamento automático, a troca de vaga, o cancelamento e a recuperação após interrupção. Rode os testes de inventário, colheita, carta, movimento, viagem, múltiplas viagens, atalhos e menu principal também sem `--headless` para conferir a captura do mouse. Confira a contagem de falhas e eventuais erros no log. Os shaders precisam ser conferidos também no modo gráfico.

## Onde editar

| Área | Arquivos principais |
| --- | --- |
| Abertura, opções e troca de cenas | [`main_menu.gd`](../scripts/ui/main_menu.gd), [`options_menu.tscn`](../scenes/ui/options_menu.tscn), [`voyage_flow.gd`](../scripts/world/voyage_flow.gd), [arte e som](arte-abertura.md) |
| Mundo, atmosfera, peixes e detritos | [`main_world.tscn`](../scenes/world/main_world.tscn), [`ocean_environment.gd`](../scripts/world/ocean_environment.gd), [`day_night_cycle.gd`](../scripts/world/day_night_cycle.gd) |
| Ondas, flutuação e profundidade da água | [`ocean_surface.gd`](../scripts/world/ocean_surface.gd), [`ocean.gdshader`](../shaders/ocean.gdshader), [`floating_wood.gd`](../scripts/items/floating_wood.gd), [`salvage_barrel.gd`](../scripts/items/salvage_barrel.gd) |
| Instrumentos, braços e mãos | [`navigation_instruments.gd`](../scripts/items/navigation_instruments.gd), [`first_person_arms.gd`](../scripts/player/first_person_arms.gd), [`hand_meshes.gd`](../scripts/player/hand_meshes.gd) |
| Atalhos e modo de corrida | [`control_bindings.gd`](../scripts/player/control_bindings.gd), [`options_menu.gd`](../scripts/ui/options_menu.gd), [`player.gd`](../scripts/player/player.gd) |
| Agachamento, passada e alimentação | [`player_stance.gd`](../scripts/player/player_stance.gd), [`stride_motion.gd`](../scripts/player/stride_motion.gd), [`meal_motion.gd`](../scripts/player/meal_motion.gd) |
| Estado do jogador e tela de morte | [`status_bars.gd`](../scripts/ui/status_bars.gd), [`survival_overlay.gd`](../scripts/ui/survival_overlay.gd) |
| Pesca e modelos em primeira pessoa | [`line_fishing.gd`](../scripts/player/line_fishing.gd), [`fishing_kit.gd`](../scripts/items/fishing_kit.gd) |
| Convés e amarrações | [`raft_details.gd`](../scripts/structures/raft_details.gd), [`timber.gdshader`](../shaders/timber.gdshader) |
| Relevo, cavernas e pontos de interesse | [`seafloor_terrain.gd`](../scripts/world/seafloor_terrain.gd), [`seafloor_generator.gd`](../scripts/world/seafloor_generator.gd), [`seafloor.gdshader`](../shaders/seafloor.gdshader) |
| Ilhas, vegetação e coleta | [`island_relief.gd`](../scripts/world/island_relief.gd), [`island_population.gd`](../scripts/world/island_population.gd), [`island_cache.gd`](../scripts/world/island_cache.gd), [`island_resource.gd`](../scripts/world/island_resource.gd) |
| Frutas e plantio | [`fruit_models.gd`](../scripts/items/fruit_models.gd), [`fruit_pickup.gd`](../scripts/world/fruit_pickup.gd), [`island_population.gd`](../scripts/world/island_population.gd) |
| Vegetação e rochas | [`island_grove.glb`](../assets/models/islands/island_grove.glb), [`island_prop_meshes.gd`](../scripts/world/island_prop_meshes.gd), [`island_grove.gdshader`](../shaders/island_grove.gdshader) |
| Modelos marinhos | [`marine_mesh.gd`](../scripts/creatures/marine_mesh.gd), [`fish_models.gd`](../scripts/creatures/fish_models.gd), [`anglerfish.gd`](../scripts/creatures/anglerfish.gd), [`blender_fish.gd`](../scripts/creatures/blender_fish.gd), [`anglerfish.glb`](../assets/models/creatures/anglerfish.glb), [`anglerfish.gdshader`](../shaders/anglerfish.gdshader), [`great_white.glb`](../assets/models/creatures/great_white.glb), [`shark_skin.gdshader`](../shaders/shark_skin.gdshader) |
| Arcos, corais e fauna | [`reef_meshes.gd`](../scripts/world/reef_meshes.gd), [`coral_habitat.gd`](../scripts/world/coral_habitat.gd), [`fish.gd`](../scripts/creatures/fish.gd), [`great_white_shark.gd`](../scripts/creatures/great_white_shark.gd) |
| Jogador, sobrevivência, ferramentas e animação | [`player.gd`](../scripts/player/player.gd), [`first_person_arms.gd`](../scripts/player/first_person_arms.gd), [`stone_axe_model.tscn`](../scenes/items/stone_axe_model.tscn), [`stone_pickaxe_model.tscn`](../scenes/items/stone_pickaxe_model.tscn) |
| Jangada, expansão e navegação | [`shipwreck_raft.gd`](../scripts/structures/shipwreck_raft.gd), [`raft_mast.gd`](../scripts/structures/raft_mast.gd), [`raft_helm.gd`](../scripts/structures/raft_helm.gd), [`paddle_motion.gd`](../scripts/player/paddle_motion.gd) |
| Cama, fogueira e combate | [`raft_bed.gd`](../scripts/structures/raft_bed.gd), [`raft_campfire.gd`](../scripts/structures/raft_campfire.gd), [`survival_combat.gd`](../scripts/items/survival_combat.gd), [`thrown_spear.gd`](../scripts/items/thrown_spear.gd) |
| Itens, receitas, menus e armazenamento | [`item_catalog.gd`](../scripts/items/item_catalog.gd), [`inventory_menu.gd`](../scripts/ui/inventory_menu.gd), [`chest_menu.gd`](../scripts/ui/chest_menu.gd), [`storage_chest.gd`](../scripts/structures/storage_chest.gd) |

## Como os sistemas se conectam

- A superfície envia as três ondas e o tempo de animação ao shader. Durante a pausa, só a superfície avança a fase das ondas. A fogueira mantém o efeito das chamas com os contadores parados e o jogador aplica a respiração ao conjunto dos braços. A boia, o barril e as tábuas usam `OceanSurface.height_at()` com a mesma fase. A água usa 180 intervalos por eixo num plano de 1.200 m. Ao mudar a subdivisão, ajuste também a distribuição da grade no shader.
- A pesca recebe o comando no evento de entrada e valida o lançamento durante o passo de física. A linha tem os estados de repouso, lançamento, espera e fisgada. Somente o sinal `caught` credita o peixe ao jogador.
- A jangada compartilha malhas entre os módulos do mesmo tamanho e variante. O teste da área ocupada pelos móveis serve à construção, ao embarque e ao renascimento.
- O terreno carrega trechos de **64 × 64 m** ao redor do jogador. Os dados de altura são compartilhados pela malha, pela colisão e pelas consultas usadas para posicionar fauna, vegetação e a jangada.
- A população das ilhas usa uma semente fixa. Coletas, cortes e mineração ficam registrados durante a partida, inclusive quando uma ilha sai da área carregada. Reiniciar o jogo começa uma nova partida.
- `IslandPopulation.advance` usa o relógio da física, independente do horário solar. Ajuste `RENEW_SECONDS` e `GROW_SECONDS` para balancear os prazos. Cada recurso conserva seu identificador ao mudar de trecho. O sistema verifica a altura, o declive, as mudas e os corpos de colisão antes de renovar. Uma estrutura terrestre precisa de um corpo de colisão que cubra sua base.
- `ItemCatalog.FRUITS` define nutrição e o item recebido após comer. Cada fruto ou cacho tem uma área na camada 16, detectada por `FruitRay` sem a coleta por proximidade. A máscara de colheita da árvore acompanha a carga dos trechos, o uso do machado e o salvamento. A copa volta a produzir após 600 segundos. A renovação automática se aplica às árvores silvestres. O jogador decide onde replantar as cultivadas.
- Os cinco acampamentos pertencem a `CastawayCamps`. Cada baú recebe água e fibras uma vez por partida. A ilha de centro (46, 99) no plano XZ sempre oferece uma bússola. Os outros quatro baús têm 60% de chance cada. O estado permanece em memória quando a ilha sai da área de carregamento.
- O relógio acompanha o pulso esquerdo e lê `DayNightCycle.time_of_day`. A bússola ocupa um slot comum. A rosa dos ventos usa a orientação horizontal do personagem com norte em −Z e leste em +X.
- Os itens e as receitas usam chaves do catálogo. Ao adicionar um item, registre o ícone, o nome e a descrição no catálogo. Para uma receita, registre as chaves e quantidades dos ingredientes no mesmo arquivo.
- `inventory` registra as quantidades totais. Depois de descontar os ingredientes, a fabricação usa `_credit_pickup()` para atribuir o atalho na primeira vaga livre, como na coleta, e a aba Inventário omite as pilhas já visíveis na barra. O menu de baú permite transferir todas as pilhas.
- O grupo `loot_container` exige uma colisão direta do `InteractionRay` a até `CONTAINER_REACH` da câmera. Confira tanto a mira quanto a ação de abrir e transferir. O baú do naufrágio permanece acessível sob a água.
- A movimentação de itens entre inventário e baú usa a quantidade que o destino aceita. A capacidade é medida em unidades. O baú inicial usa a mesma lógica de armazenamento do baú fabricado e tem uma cena derivada própria para o visual e a capacidade.
- O tubarão-branco veio do Tripo Studio com 6.043 triângulos. O GLB usa textura embutida e mede cerca de 4,60 m, com o focinho em −Z. O material de cada instância anima a cauda, as nadadeiras e a mandíbula.
- O modelo do baú inicial veio do Tripo Studio. O [GLB incluído](../assets/models/raft/starter_nautical_chest.glb) foi convertido para um formato importável pela versão da Godot usada no projeto.

### Braços em primeira pessoa

O [modelo do Blender 2.79](../assets/models/player/castaway_arms.glb) contém o braço esquerdo em metros, com a origem no pulso. A mão direita usa a mesma malha espelhada e um esqueleto independente. Cada braço tem 19 ossos e 6.986 triângulos, incluindo a manga. Ao reexportar, preserve os pesos da pele, as cores por vértice, os UVs e a hierarquia `Armature/Skeleton3D/Forearm` importada no Godot. Os nomes `Shirt` e `Cuff` identificam as duas partes da manga.

O [controle das mãos](../scripts/player/hand_meshes.gd) distribui a rotação pelo antebraço e pelo punho. O movimento dos itens continua nos nós da cena do jogador. Para ajustar a pegada, use `GRIP_OFFSET` no espaço da palma. A dobra de cada dedo usa três articulações. Confira a posição dos polegares no [nado](imagens/nado.jpg), o [apoio na borda da jangada](imagens/embarque.jpg), a [remada](imagens/remada.jpg), a [pilotagem](imagens/pilotagem.jpg) e a [leitura do relógio](imagens/navegacao.jpg).

### Salvamento da viagem

O menu principal e a pausa usam a mesma cena de opções. O jogo grava som e vídeo em `user://opcoes.cfg` ao fechar as opções e os atalhos em `user://controles.cfg`. Viagens antigas fornecem as preferências de vídeo enquanto não houver um perfil geral. Preserve a grafia original de `application/config/name` até migrar a pasta de dados, pois ela determina onde a Godot procura os arquivos do jogador.

[VoyageSlots](../scripts/world/voyage_slots.gd) administra as pastas `user://viagens/01/` a `user://viagens/04/`. O identificador zero representa uma partida ainda sem vaga. [VoyageFlow](../scripts/world/voyage_flow.gd) passa a vaga escolhida para o mundo ao carregar. Uma partida nova só recebe vaga após gravar com sucesso. Os testes instanciam `Slots.new(pasta_temporaria)` e passam o diretório isolado para cada cena.

O [controle do arquivo](../scripts/world/voyage_file.gd) verifica a versão e o SHA-256 do conteúdo, relê o arquivo temporário e mantém a gravação anterior de cada viagem em `viagem.json.bak`. O campo opcional `elapsed` registra o tempo jogado em segundos e `saved_at` ordena as partidas. Quando encontra o formato antigo em `user://viagem.json`, o jogo copia o arquivo e a reserva disponível para a primeira pasta, verificando os arquivos antes de concluir a importação. Abra **Projeto → Abrir pasta de dados do usuário** no editor para localizar os arquivos.

Quando o jogador confirma a substituição de uma viagem, o jogo valida a nova gravação em uma pasta separada antes de trocar as pastas. Se o jogo fechar durante a troca, a próxima consulta recupera a pasta anterior quando a definitiva estiver ausente. A reserva da viagem descartada não passa para a nova.

O mundo conta 300 segundos de jogo ativo entre gravações. A morte e a pausa suspendem o contador e o embarque adia a gravação. O [indicador de salvamento](../scripts/ui/save_spinner.gd) aparece por 1,35 s após uma gravação bem-sucedida. Em caso de erro de escrita, o jogo avisa e tenta novamente em 30 s. O [Diário de bordo](../scenes/ui/voyage_picker.tscn) apresenta as viagens no menu principal e pede confirmação na pausa quando falta uma vaga.

O [estado da viagem](../scripts/world/voyage_state.gd) é aplicado em uma nova instância de `main_world.tscn`. O terreno restaura os registros alterados antes de gerar colisões ao redor da posição salva. A vegetação silvestre usa identificadores da geração determinística. Mudanças na ordem de geração ou nos caminhos dos baús fixos exigem uma migração de versão. A carta comprime páginas de duas componentes por célula. Cardumes e efeitos transitórios são recriados.

### Carta náutica

O [registro de exploração](../scripts/world/chart_log.gd) amostra o terreno em passos de 2 m, num raio de 13 células em torno do jogador. A carga de uma ilha e o salto ao renascer deixam as regiões intermediárias em branco. As páginas de 64 × 64 células guardam relevo e cobertura em canais distintos e duram uma partida. A origem de cada página usa divisão com arredondamento para baixo, inclusive em coordenadas negativas.

A [interface](../scripts/ui/sea_chart.gd) atualiza a textura de 512 × 512 amostras quando há novas descobertas ou troca de página central com a carta aberta. O [shader](../shaders/sea_chart.gdshader) pinta a profundidade, a linha da costa e o relevo sobre o papel. Ao testar, navegue com a carta fechada, abra com **M**, marque um ponto, aproxime com a roda e volte ao personagem com **Espaço**. Confira o indicador de rumo com e sem bússola na mochila.

### Equipamentos e jangada

**Direção de arte.** A jangada é improvisada com restos de um naufrágio. Use tábuas com veios visíveis, ferragens reaproveitadas, cordas, fibras e lona sem pintura. O desgaste deve acompanhar o uso de cada peça. Preserve a cor natural de alimentos e materiais novos. Use a rosa dos ventos apenas na carta e no mostrador da bússola. A vela usa o mesmo [tecido](../shaders/canvas.gdshaderinc) rasgado, recolhido ou aberto.

O [convés](../scripts/structures/raft_details.gd) inicial usa uma malha de 4,2 m de lado com pontas quebradas ao longo dos veios. As extensões de 2,1 m têm cortes mais regulares. As colisões são planas para que o jogador atravesse as juntas. Ao alterar `TILE_SIZE`, confira as colisões da cena, os encaixes da cama, as amarras e a posição do leme.

O [timão](../scenes/structures/raft_helm.tscn) fica a boreste, com espaço para o piloto na direção +Z da roda. O leme continua no centro da popa. Reserve a área de giro da cana do leme e o posto do piloto ao validar construções. Teste a visão da proa com a vela aberta, as mãos na roda, a bússola e o relógio. O [teste do estaleiro](../tests/test_nautical_art.gd) confere a instalação, o acesso ao posto, a orientação da roda e o alinhamento do machado com a mira no quadro do corte.

As bibliotecas [castaway_kit](../assets/models/raft/castaway_kit.glb), [raft_fittings](../assets/models/raft/raft_fittings.glb) e [stores](../assets/models/raft/stores.glb) vêm do Blender 2.79. Ao reexportar, mantenha metros, nomes, origens locais, cores de vértice e coordenadas UV. O canal U indica o acabamento em [nautical.gdshader](../shaders/nautical.gdshader). O [carregador](../scripts/items/nautical_art.gd) compartilha as malhas e ignora a disposição das peças na bancada de edição. Os 24 ícones em [assets/ui/items](../assets/ui/items) são PNGs de 128 × 128 gerados previamente no Godot.

O [convés](../scripts/structures/raft_details.gd) usa tábuas procedurais. Ao instalar um módulo, [shipwreck_raft.gd](../scripts/structures/shipwreck_raft.gd) recalcula as quatro bordas afetadas. A chave `2 * célula + direção` é igual nos dois lados da emenda. A [prévia](../scripts/structures/placement_preview.gd) aplica um material próprio sem modificar a malha compartilhada.

O baú fabricado usa as peças `Locker`, `Cover` e `Clasp`. O modelo [Mariner](../assets/models/raft/mariner_chest.glb) é exclusivo da [comparação](../scenes/structures/chest_comparison.tscn) executada com **F6**. A cena conserva a escala e a orientação do baú original de 25 unidades e conta os triângulos do nível de maior detalhe.

### Peixes e vegetação

O jogo carrega os GLBs exportados do Blender 2.79. Os arquivos de edição `.blend` ficam fora do projeto. Para rever os peixes procedurais no oceano, desmarque `Use Blender Model` no nó raiz de [`fish.tscn`](../scenes/creatures/fish.tscn). A espécie, a coleta e o movimento usam a mesma lógica nas duas versões.

| Espécie | Triângulos no detalhe máximo |
| --- | ---: |
| [Peixe-recife](../assets/models/creatures/reef_fish.glb) | 2.676 |
| [Peixe-leque](../assets/models/creatures/fan_fish.glb) | 2.796 |
| [Peixe-prateado](../assets/models/creatures/silver_fish.glb) | 2.832 |
| [Peixe-lanterna](../assets/models/creatures/anglerfish.glb) | 9.048 |

Abra [`anglerfish_comparison.tscn`](../scenes/creatures/anglerfish_comparison.tscn) e pressione **F6**. Selecione a espécie com **← / →**. **1** e **2** isolam o original e o modelo do Blender, respectivamente. **3** compara os dois na mesma escala. **4** mostra a [galeria](imagens/galeria-peixes.jpg) com escala ajustada por espécie. Arraste para girar e use a roda para ajustar o zoom. **Espaço** pausa o nado, **L** alterna a luz e **R** restaura a vista.

Ao reexportar os peixes, use metros, aponte o focinho para −Z e mantenha os pivôs de `Body`, `TailPivot`, `Fin_L` e `Fin_R`. No peixe-lanterna, preserve também `Lure` e o marcador `Glow` no bulbo. As cores vêm dos vértices e o canal U identifica as partes do corpo para os shaders. A luz da isca perde intensidade entre 5 e 8 m da câmera.

Cada espécie compartilha malhas e material durante o nado. O item de inventário usa o peixe-recife para todas as capturas. Cada fogueira controla o parâmetro `roast` de [`fish_scales.gdshader`](../shaders/fish_scales.gdshader) em uma cópia do material para dourar o peixe ao longo dos cinco segundos de preparo.

A biblioteca das ilhas guarda as árvores `Palm`, `Banana`, `Apple` e `Canopy`. Cada uma tem uma versão simplificada com sufixo `Far`. O Godot usa as coordenadas locais das malhas e seleciona o nível de detalhe pelo tamanho projetado na tela. Preserve a origem na base do tronco e confira a posição dos frutos ao editar as copas. As moitas de grama usam instâncias e [movimento pelo vento](../shaders/island_grass.gdshader).

## Roteiro de teste manual

1. **Partida e retorno à jangada.** Inicie com **F5**, escolha **Novo jogo**, colete madeira flutuante, entre na água e nade em direção a uma borda livre. A subida deve disparar perto do convés.
2. **Navegação.** Com o remo equipado, reme por cada lateral e dê ré. Repare o mastro com 8 madeiras e confirme que **E** alterna a vela após o conserto.
3. **Baús.** Abra o baú inicial e confirme o limite de 25 unidades. Arraste e dê dois cliques nos dois sentidos. Com o baú quase cheio, tente depositar uma pilha maior que o espaço disponível.
4. **Ilhas e machado.** Desembarque, colete fibras e pedra e fabrique o machado. Corte uma árvore, afaste-se e volte. O toco deve continuar no lugar. Quebre o baú inicial com itens guardados e confira a devolução ao inventário.
5. **Mergulho.** Visite uma área rasa, o naufrágio e uma área profunda. Confira a profundidade no HUD, a colisão do fundo e a distribuição de corais e peixes.
6. **Picareta e terreno.** Fabrique a picareta com 3 madeiras, 2 fibras e 2 pedras. Visite uma ilha maior e observe a transição da praia para a floresta. Mine rochas de tamanhos diferentes e confira se elas encolhem a cada golpe, mantêm o progresso após o trecho recarregar e rendem mais quando são maiores.
7. **Sobrevivência na jangada.** Encaixe um módulo à borda, atravesse a junção e confira a remada e o embarque pela nova borda. Instale a cama e a fogueira. Durma à noite e prepare um peixe com a fogueira acesa por faíscas.
8. **Combate.** Equipe a adaga e a lança. Confira que a adaga causa mais dano e que a lança acerta mais longe. Arremesse a lança e recolha o mesmo item depois que parar.
9. **Navegação e pesca.** Segure **T** de dia e à noite. Pegue a bússola de um baú de náufrago e confira se o norte permanece fixo no mundo enquanto gira a câmera e mergulha. Equipe a vara e tente lançar contra o piso e depois em água livre. Confira a boia, a fisgada e a entrega de um único peixe.
10. **Gráficos.** Compare os três modos em Esc → Opções. Confira a nitidez dos textos, as sombras no convés e a transição da superfície para o mergulho.
