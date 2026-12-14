# Guia de desenvolvimento

## Ambiente local

Use a edição Standard da Godot 4.7.2 e abra `project.godot`. A cena que inicia a partida é [`main_world.tscn`](../scenes/world/main_world.tscn). O projeto usa GDScript, o renderizador Compatibility e a física Jolt. O jogo usa os modelos e as texturas incluídos em `assets/`.

Ao executar pela linha de comando a partir da raiz, use o caminho do binário da Godot ou o comando `godot` se ele estiver no PATH. No Windows, prefira a edição do executável com sufixo `_console.exe` para ver o log.

```bash
godot --headless --path . --import
godot --headless --path . --quit-after 180
```

O primeiro comando importa os recursos de um clone limpo. O segundo abre a cena principal e encerra após 180 quadros. Para verificar shaders e interação, rode também pelo editor com **F5**.

Versione as cenas, scripts, recursos de origem e os arquivos `.uid` e `.import` associados. O cache local `.godot/` é recriado na importação.

## Testes de integração

Após a importação, execute na raiz do projeto com Godot 4.7.2. Os testes usam a cena principal e dispensam plugins.

```bash
godot --headless --path . --fixed-fps 60 --script res://tests/test_expedition.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_inventory.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_navigation.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_harvest.gd
```

O primeiro cobre o barril, o ciclo de luz, os pontos de embarque e renascimento, a pesca, a pausa e as opções gráficas. O segundo simula teclado e mouse para validar inventário, barra rápida, receitas, consumo e perda de itens. O terceiro confere o relógio, os rumos da bússola, o saque e a persistência dos baús entre visitas, além das malhas marinhas e da escala do tubarão. O quarto exercita queda e consumo de frutas, plantio, recarga de terreno, bloqueio por construções e renovação em outro trecho da ilha. Para testar o evento de clique com o mouse capturado, rode o quarto comando sem `--headless`. Confira a contagem de falhas e eventuais erros no log. Os shaders precisam ser conferidos também no modo gráfico.

## Onde editar

| Área | Arquivos principais |
| --- | --- |
| Cena principal, atmosfera, peixes e detritos | [`main_world.tscn`](../scenes/world/main_world.tscn), [`ocean_environment.gd`](../scripts/world/ocean_environment.gd), [`day_night_cycle.gd`](../scripts/world/day_night_cycle.gd) |
| Ondas, flutuação e profundidade da água | [`ocean_surface.gd`](../scripts/world/ocean_surface.gd), [`ocean.gdshader`](../shaders/ocean.gdshader), [`floating_wood.gd`](../scripts/items/floating_wood.gd), [`salvage_barrel.gd`](../scripts/items/salvage_barrel.gd) |
| Instrumentos, braços e mãos | [`navigation_instruments.gd`](../scripts/items/navigation_instruments.gd), [`first_person_arms.gd`](../scripts/player/first_person_arms.gd), [`hand_meshes.gd`](../scripts/player/hand_meshes.gd) |
| Estado do jogador e tela de morte | [`status_bars.gd`](../scripts/ui/status_bars.gd), [`survival_overlay.gd`](../scripts/ui/survival_overlay.gd) |
| Pesca e modelos em primeira pessoa | [`line_fishing.gd`](../scripts/player/line_fishing.gd), [`fishing_kit.gd`](../scripts/items/fishing_kit.gd) |
| Convés e amarrações | [`raft_details.gd`](../scripts/structures/raft_details.gd), [`timber.gdshader`](../shaders/timber.gdshader) |
| Relevo, cavernas e pontos de interesse | [`seafloor_terrain.gd`](../scripts/world/seafloor_terrain.gd), [`seafloor_generator.gd`](../scripts/world/seafloor_generator.gd), [`seafloor.gdshader`](../shaders/seafloor.gdshader) |
| Ilhas, vegetação e coleta | [`island_relief.gd`](../scripts/world/island_relief.gd), [`island_population.gd`](../scripts/world/island_population.gd), [`island_cache.gd`](../scripts/world/island_cache.gd), [`island_resource.gd`](../scripts/world/island_resource.gd) |
| Frutas e plantio | [`fruit_models.gd`](../scripts/items/fruit_models.gd), [`fruit_pickup.gd`](../scripts/world/fruit_pickup.gd), [`island_population.gd`](../scripts/world/island_population.gd) |
| Modelos marinhos | [`marine_mesh.gd`](../scripts/creatures/marine_mesh.gd), [`fish_models.gd`](../scripts/creatures/fish_models.gd), [`anglerfish.gd`](../scripts/creatures/anglerfish.gd), [`great_white.glb`](../assets/models/creatures/great_white.glb), [`shark_skin.gdshader`](../shaders/shark_skin.gdshader) |
| Arcos, corais e fauna | [`reef_meshes.gd`](../scripts/world/reef_meshes.gd), [`coral_habitat.gd`](../scripts/world/coral_habitat.gd), [`fish.gd`](../scripts/creatures/fish.gd), [`great_white_shark.gd`](../scripts/creatures/great_white_shark.gd) |
| Jogador, sobrevivência, ferramentas e animação | [`player.gd`](../scripts/player/player.gd), [`first_person_arms.gd`](../scripts/player/first_person_arms.gd), [`stone_axe_model.tscn`](../scenes/items/stone_axe_model.tscn), [`stone_pickaxe_model.tscn`](../scenes/items/stone_pickaxe_model.tscn) |
| Jangada, expansão e navegação | [`shipwreck_raft.gd`](../scripts/structures/shipwreck_raft.gd), [`raft_mast.gd`](../scripts/structures/raft_mast.gd), [`raft_helm.gd`](../scripts/structures/raft_helm.gd), [`paddle_motion.gd`](../scripts/player/paddle_motion.gd) |
| Cama, fogueira e combate | [`raft_bed.gd`](../scripts/structures/raft_bed.gd), [`raft_campfire.gd`](../scripts/structures/raft_campfire.gd), [`survival_combat.gd`](../scripts/items/survival_combat.gd), [`thrown_spear.gd`](../scripts/items/thrown_spear.gd) |
| Itens, receitas, menus e armazenamento | [`item_catalog.gd`](../scripts/items/item_catalog.gd), [`inventory_menu.gd`](../scripts/ui/inventory_menu.gd), [`chest_menu.gd`](../scripts/ui/chest_menu.gd), [`storage_chest.gd`](../scripts/structures/storage_chest.gd) |

## Como os sistemas se conectam

- A superfície envia as três ondas e o tempo de simulação ao shader. A boia, o barril e as tábuas usam `OceanSurface.height_at()` com a mesma fase. A água usa 180 intervalos por eixo num plano de 1.200 m. Ao mudar a subdivisão, ajuste também a distribuição da grade no shader.
- A pesca recebe o comando no evento de entrada e valida o lançamento durante o passo de física. A linha tem os estados de repouso, lançamento, espera e fisgada. Somente o sinal `caught` credita o peixe ao jogador.
- A jangada compartilha malhas entre os módulos do mesmo tamanho e variante. O teste da área ocupada pelos móveis serve à construção, ao embarque e ao renascimento.
- O terreno carrega trechos de **64 × 64 m** ao redor do jogador. Os dados de altura são compartilhados pela malha, pela colisão e pelas consultas usadas para posicionar fauna, vegetação e a jangada.
- A população das ilhas usa uma semente fixa. Coletas, cortes e mineração ficam registrados durante a partida, inclusive quando uma ilha sai da área carregada. Reiniciar o jogo começa uma nova partida.
- `IslandPopulation.advance` usa o relógio da física, independente do horário solar. Ajuste `RENEW_SECONDS` e `GROW_SECONDS` para balancear os prazos. Cada recurso conserva seu identificador ao mudar de trecho. O sistema verifica a altura, o declive, as mudas e os corpos de colisão antes de renovar. Uma estrutura terrestre precisa de um corpo de colisão que cubra sua base.
- `ItemCatalog.FRUITS` define nutrição e o item recebido após comer. O primeiro golpe e a derrubada geram frutas no nó `FallenFruit`. O número de golpes restantes evita duplicação ao revisitar uma árvore. A renovação automática se aplica às árvores silvestres. O jogador decide onde replantar as cultivadas.
- Os cinco acampamentos pertencem a `CastawayCamps`. Cada baú recebe água e fibras uma vez por partida. A ilha de centro (46, 99) no plano XZ sempre oferece uma bússola. Os outros quatro baús têm 60% de chance cada. O estado permanece em memória quando a ilha sai da área de carregamento.
- O relógio acompanha o pulso esquerdo e lê `DayNightCycle.time_of_day`. A bússola ocupa um slot comum. A rosa dos ventos usa a orientação horizontal do personagem com norte em −Z e leste em +X.
- Os itens e as receitas usam chaves do catálogo. Ao adicionar um item, registre o ícone, o nome e a descrição no catálogo. Para uma receita, registre as chaves e quantidades dos ingredientes no mesmo arquivo.
- A movimentação de itens entre inventário e baú usa a quantidade que o destino aceita. A capacidade é medida em unidades. O baú inicial usa a mesma lógica de armazenamento do baú fabricado e tem uma cena derivada própria para o visual e a capacidade.
- O tubarão-branco veio do Tripo Studio com 6.043 triângulos. O GLB usa textura embutida e mede cerca de 4,60 m, com o focinho em −Z. O material de cada instância anima a cauda, as nadadeiras e a mandíbula. A malha do peixe-lanterna é procedural. A luz da isca perde intensidade entre 5 e 8 m de distância da câmera.
- O modelo do baú inicial veio do Tripo Studio. O [GLB incluído](../assets/models/raft/starter_nautical_chest.glb) foi convertido para um formato importável pela versão da Godot usada no projeto.

## Roteiro de teste manual

1. **Partida e retorno à jangada.** Inicie com **F5**, colete madeira flutuante, entre na água e nade em direção a uma borda livre. A subida deve disparar perto do convés.
2. **Navegação.** Com o remo equipado, reme por cada lateral e dê ré. Repare o mastro com 8 madeiras e confirme que **E** alterna a vela após o conserto.
3. **Baús.** Abra o baú inicial e confirme o limite de 25 unidades. Arraste e dê dois cliques nos dois sentidos. Com o baú quase cheio, tente depositar uma pilha maior que o espaço disponível.
4. **Ilhas e machado.** Desembarque, colete fibras e pedra e fabrique o machado. Corte uma árvore, afaste-se e volte. O toco deve continuar no lugar. Quebre o baú inicial com itens guardados e confira a devolução ao inventário.
5. **Mergulho.** Visite uma área rasa, o naufrágio e uma área profunda. Confira a profundidade no HUD, a colisão do fundo e a distribuição de corais e peixes.
6. **Picareta e terreno.** Fabrique a picareta com 3 madeiras, 2 fibras e 2 pedras. Visite uma ilha maior e observe a transição da praia para a floresta. Mine rochas de tamanhos diferentes e confira se elas encolhem a cada golpe, mantêm o progresso após o trecho recarregar e rendem mais quando são maiores.
7. **Sobrevivência na jangada.** Encaixe um módulo à borda, atravesse a junção e confira a remada e o embarque pela nova borda. Instale a cama e a fogueira. Durma à noite e prepare um peixe com a fogueira acesa por faíscas.
8. **Combate.** Equipe a adaga e a lança. Confira que a adaga causa mais dano e que a lança acerta mais longe. Arremesse a lança e recolha o mesmo item depois que parar.
9. **Navegação e pesca.** Segure **T** de dia e à noite. Pegue a bússola de um baú de náufrago e confira se o norte permanece fixo no mundo enquanto gira a câmera e mergulha. Equipe a vara e tente lançar contra o piso e depois em água livre. Confira a boia, a fisgada e a entrega de um único peixe.
10. **Gráficos.** Compare os três modos em Esc → Opções. Confira a nitidez dos textos, as sombras no convés e a transição da superfície para o mergulho.
