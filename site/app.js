'use strict';

const pad = (value) => String(value).padStart(2, '0');
const ROMAN_NUMERALS = ['', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X'];
const toRoman = (value) => ROMAN_NUMERALS[value] || String(value);
const IMAGE_EXTENSION = 'jpg';
const pagePaths = (folder, count, series = 'seven-wonders') =>
  Array.from({ length: count }, (_, index) => `./assets/${series}/${folder}/page-${pad(index + 1)}.${IMAGE_EXTENSION}`);
const pagesWithCover = (cover, folder, count, series = 'seven-wonders') => [cover, ...pagePaths(folder, count, series)];

const LIBRARY = {
  updatedAt: '2026-06-25',
  series: [
    {
      id: 'seven-wonders',
      title: '世界七大奇迹',
      subtitle: '从启航到金字塔、空中花园、奥林匹亚、阿尔忒弥斯神庙、摩索拉斯陵墓、罗德岛巨像、亚历山大港灯塔与新的旅程，慢慢收集每一次探险。',
      label: '系列书架',
      books: [
        {
          id: 'voyage',
          title: '会醒来的奇迹地图',
          sequence: '第一章',
          summary: '奇迹不是魔法，而是人类把最难的事做成了。',
          cover: './assets/seven-wonders/voyage/cover.jpg',
          pdf: './assets/seven-wonders/pdf/voyage.pdf',
          pages: pagesWithCover('./assets/seven-wonders/voyage/cover.jpg', 'voyage', 8),
        },
        {
          id: 'pyramids',
          title: '金字塔里的力之钥',
          sequence: '第二章',
          summary: '奇迹不是魔法，而是智慧、工具与合作。',
          cover: './assets/seven-wonders/pyramids/cover.jpg',
          pdf: './assets/seven-wonders/pdf/pyramids.pdf',
          pages: pagesWithCover('./assets/seven-wonders/pyramids/cover.jpg', 'pyramids', 22),
        },
        {
          id: 'sky-garden',
          title: '会把水送上天空的花园',
          sequence: '第三章',
          summary: '腓尼基商人与水之匙，把孩子带进巴比伦空中花园的秘密。',
          cover: './assets/seven-wonders/sky-garden/cover.jpg',
          pdf: './assets/seven-wonders/pdf/sky-garden.pdf',
          pages: pagesWithCover('./assets/seven-wonders/sky-garden/cover.jpg', 'sky-garden', 24),
        },
        {
          id: 'olympia',
          title: '奥林匹亚的光之匙',
          sequence: '第四章',
          summary: '奇迹不只来自力量，也来自观看。',
          cover: './assets/seven-wonders/olympia/cover.jpg',
          pdf: './assets/seven-wonders/pdf/olympia.pdf',
          pages: pagesWithCover('./assets/seven-wonders/olympia/cover.jpg', 'olympia', 24),
        },
        {
          id: 'artemis-temple',
          title: '月光下的结构之匙',
          sequence: '第五章',
          summary: '奇迹不只来自美丽，也来自支撑。',
          cover: './assets/seven-wonders/artemis-temple/cover.jpg',
          pdf: './assets/seven-wonders/pdf/artemis-temple.pdf',
          pages: pagesWithCover('./assets/seven-wonders/artemis-temple/cover.jpg', 'artemis-temple', 24),
        },
        {
          id: 'mausoleum',
          title: '让记忆站起来的陵墓',
          sequence: '第六章',
          summary: '摩索拉斯陵墓与记忆之匙，把想念变成可以被看见的形状。',
          cover: './assets/seven-wonders/mausoleum/cover.jpg',
          pdf: './assets/seven-wonders/pdf/mausoleum.pdf',
          pages: pagesWithCover('./assets/seven-wonders/mausoleum/cover.jpg', 'mausoleum', 24),
        },
        {
          id: 'rhodes',
          title: '铜巨人与自由之匙',
          sequence: '第七章',
          summary: '罗德岛巨像与自由之匙，让孩子看见海风、工程与守护的力量。',
          cover: './assets/seven-wonders/rhodes/cover.jpg',
          pdf: './assets/seven-wonders/pdf/rhodes.pdf',
          pages: pagesWithCover('./assets/seven-wonders/rhodes/cover.jpg', 'rhodes', 24),
        },
        {
          id: 'alexandria',
          title: '黑夜里的方向之匙',
          sequence: '第八章',
          summary: '亚历山大港灯塔与方向之匙，在黑夜和海风里点亮回家的路。',
          cover: './assets/seven-wonders/alexandria/cover.jpg',
          pdf: './assets/seven-wonders/pdf/alexandria.pdf',
          pages: pagesWithCover('./assets/seven-wonders/alexandria/cover.jpg', 'alexandria', 24),
        },
        {
          id: 'new-journey',
          title: '星空指引新的旅程',
          sequence: '第九章',
          summary: '七把钥匙之后，星空地图指向新的旅程。',
          cover: './assets/seven-wonders/new-journey/cover.jpg',
          pdf: './assets/seven-wonders/pdf/new-journey.pdf',
          pages: pagesWithCover('./assets/seven-wonders/new-journey/cover.jpg', 'new-journey', 16),
        },
      ],
    },
    {
      id: 'ancient-egypt',
      title: '古文明穿越之旅 · 古埃及篇',
      subtitle: '西蒙、米拉、托比和诺诺穿越传送门来到尼罗河谷，跟随智慧之神托特，一卷一卷破解这片土地上的古老智慧。',
      label: '古埃及篇',
      books: [
        {
          id: 'nile-flood',
          title: '尼罗河的涨落',
          sequence: '第一卷',
          summary: '孩子们和托特一起在尼罗河边住下，用观察、刻度和星空找出洪水到来的规律。',
          cover: './assets/ancient-egypt/nile-flood/cover.jpg',
          pdf: './assets/ancient-egypt/pdf/nile-flood.pdf',
          pages: pagesWithCover('./assets/ancient-egypt/nile-flood/cover.jpg', 'nile-flood', 22, 'ancient-egypt'),
        },
        {
          id: 'land-survey',
          title: '土地的丈量',
          sequence: '第二卷',
          summary: '洪水退去后田界全消失，两户村民争得面红耳赤——12 节绳子拉出 3-4-5 直角，孩子们重新丈量田地。',
          cover: './assets/ancient-egypt/land-survey/cover.jpg',
          pdf: './assets/ancient-egypt/pdf/land-survey.pdf',
          pages: pagesWithCover('./assets/ancient-egypt/land-survey/cover.jpg', 'land-survey', 22, 'ancient-egypt'),
        },
        {
          id: 'pyramid-shadow',
          title: '测量金字塔',
          sequence: '第三卷',
          summary: '孩子们站在金字塔脚下抬头看不到顶——用一根木棍和它的影子量出了真高度。',
          cover: './assets/ancient-egypt/pyramid-shadow/cover.jpg',
          pdf: './assets/ancient-egypt/pdf/pyramid-shadow.pdf',
          pages: pagesWithCover('./assets/ancient-egypt/pyramid-shadow/cover.jpg', 'pyramid-shadow', 22, 'ancient-egypt'),
        },
        {
          id: 'hieroglyphs',
          title: '象形文字密码',
          sequence: '第四卷',
          summary: '为了读懂密室里的指引，孩子们进抄写学校学会象形文字和古埃及数字。',
          cover: './assets/ancient-egypt/hieroglyphs/cover.jpg',
          pdf: './assets/ancient-egypt/pdf/hieroglyphs.pdf',
          pages: pagesWithCover('./assets/ancient-egypt/hieroglyphs/cover.jpg', 'hieroglyphs', 22, 'ancient-egypt'),
        },
        {
          id: 'sky-calendar',
          title: '星空就是日历',
          sequence: '第五卷',
          summary: '孩子们爬上神庙顶端的观测台，跟着托特把星空读成一本一年 365 天的日历。',
          cover: './assets/ancient-egypt/sky-calendar/cover.jpg',
          pdf: './assets/ancient-egypt/pdf/sky-calendar.pdf',
          pages: pagesWithCover('./assets/ancient-egypt/sky-calendar/cover.jpg', 'sky-calendar', 22, 'ancient-egypt'),
        },
        {
          id: 'mummies-myths',
          title: '法老为什么要做木乃伊',
          sequence: '第六卷',
          summary: '在工匠村工坊里，孩子们跟年轻女祭司娜拉认识古埃及众神，理解为什么古人愿意花 70 天保存身体——因为爱与记忆要有归处。',
          cover: './assets/ancient-egypt/mummies-myths/cover.jpg',
          pdf: './assets/ancient-egypt/pdf/mummies-myths.pdf',
          pages: pagesWithCover('./assets/ancient-egypt/mummies-myths/cover.jpg', 'mummies-myths', 22, 'ancient-egypt'),
        },
        {
          id: 'tomb-secrets',
          title: '法老陵墓的秘密',
          sequence: '第七卷',
          summary: '在法老陵墓里破解对称机关，学会用几何与对称守护珍贵的记忆。',
          cover: './assets/ancient-egypt/tomb-secrets/cover.jpg',
          pdf: './assets/ancient-egypt/pdf/tomb-secrets.pdf',
          pages: pagesWithCover('./assets/ancient-egypt/tomb-secrets/cover.jpg', 'tomb-secrets', 22, 'ancient-egypt'),
        },
      ],
    },
    {
      id: 'two-rivers',
      title: '古文明穿越之旅 · 两河流域篇',
      subtitle: '西蒙、米拉、托比和诺诺穿越传送门来到底格里斯河与幼发拉底河之间，跟随泥板上的智者，破解人类最早的城市与文字。',
      label: '两河流域篇',
      books: [
        {
          id: 'uruk-first-city',
          title: '两条大河和最早的城市',
          sequence: '第一卷',
          summary: '孩子们跟着泥泥来到乌鲁克，用世界时间轴和城市线索解开“城市为什么会出现”的第一个谜题。',
          cover: './assets/two-rivers/uruk-first-city/cover.jpg',
          pdf: './assets/two-rivers/pdf/uruk-first-city.pdf',
          pages: pagesWithCover('./assets/two-rivers/uruk-first-city/cover.jpg', 'uruk-first-city', 22, 'two-rivers'),
        },
        {
          id: 'clay-tablet-counting',
          title: '泥板上的小钉子字',
          sequence: '第二卷',
          summary: '一张丢失的仓库清单让孩子们发现，楔形文字最早是为了记账和管理物品。',
          cover: './assets/two-rivers/clay-tablet-counting/cover.jpg',
          pdf: './assets/two-rivers/pdf/clay-tablet-counting.pdf',
          pages: pagesWithCover('./assets/two-rivers/clay-tablet-counting/cover.jpg', 'clay-tablet-counting', 22, 'two-rivers'),
        },
        {
          id: 'canal-salt-puzzle',
          title: '运河里的水路大作战',
          sequence: '第三卷',
          summary: '孩子们修复堵住的水渠，也看见长期灌溉带来的盐碱化，让文明的脆弱性第一次显现。',
          cover: './assets/two-rivers/canal-salt-puzzle/cover.jpg',
          pdf: './assets/two-rivers/pdf/canal-salt-puzzle.pdf',
          pages: pagesWithCover('./assets/two-rivers/canal-salt-puzzle/cover.jpg', 'canal-salt-puzzle', 22, 'two-rivers'),
        },
        {
          id: 'wheel-plow-animals',
          title: '会转的轮子和会拉车的牛',
          sequence: '第四卷',
          summary: '从陶轮、车轮到犁和驯化动物，孩子们破解“为什么转起来就省力”的发明谜题。',
          cover: './assets/two-rivers/wheel-plow-animals/cover.jpg',
          pdf: './assets/two-rivers/pdf/wheel-plow-animals.pdf',
          pages: pagesWithCover('./assets/two-rivers/wheel-plow-animals/cover.jpg', 'wheel-plow-animals', 22, 'two-rivers'),
        },
        {
          id: 'ziggurat-star-clock',
          title: '通向星星的阶梯塔',
          sequence: '第五卷',
          summary: '孩子们登上阶梯塔观察天空，发现巴比伦人的60进制、星座和时间观念仍留在今天的钟表里。',
          cover: './assets/two-rivers/ziggurat-star-clock/cover.jpg',
          pdf: './assets/two-rivers/pdf/ziggurat-star-clock.pdf',
          pages: pagesWithCover('./assets/two-rivers/ziggurat-star-clock/cover.jpg', 'ziggurat-star-clock', 22, 'two-rivers'),
        },
        {
          id: 'faraway-seal-market',
          title: '热闹集市的远方印章',
          sequence: '第六卷',
          summary: '一枚陌生印章把孩子们带进贸易谜题，也为后续印度河文明埋下伏笔。',
          cover: './assets/two-rivers/faraway-seal-market/cover.jpg',
          pdf: './assets/two-rivers/pdf/faraway-seal-market.pdf',
          pages: pagesWithCover('./assets/two-rivers/faraway-seal-market/cover.jpg', 'faraway-seal-market', 22, 'two-rivers'),
        },
        {
          id: 'laws-on-stone',
          title: '规则写在石头上',
          sequence: '第七卷',
          summary: '孩子们比较乌尔纳姆法典和汉谟拉比法典，理解法律如何从“写下来”开始慢慢追求更公平。',
          cover: './assets/two-rivers/laws-on-stone/cover.jpg',
          pdf: './assets/two-rivers/pdf/laws-on-stone.pdf',
          pages: pagesWithCover('./assets/two-rivers/laws-on-stone/cover.jpg', 'laws-on-stone', 22, 'two-rivers'),
        },
        {
          id: 'library-of-gilgamesh',
          title: '泥板图书馆和故事王',
          sequence: '第八卷',
          summary: '在亚述巴尼拔图书馆里，孩子们找到《吉尔伽美什史诗》，看见故事如何保存、传播、失传又被重新读懂。',
          cover: './assets/two-rivers/library-of-gilgamesh/cover.jpg',
          pdf: './assets/two-rivers/pdf/library-of-gilgamesh.pdf',
          pages: pagesWithCover('./assets/two-rivers/library-of-gilgamesh/cover.jpg', 'library-of-gilgamesh', 22, 'two-rivers'),
        },
      ],
    },
    {
      id: 'indus-valley',
      title: '古文明穿越之旅 · 古印度篇',
      subtitle: '西蒙、米拉、托比和诺诺接续两河篇的远方方形印章，来到印度河流域，跟随穆罗和米娜瓦探索摩亨佐-达罗、哈拉帕与古城里的工程智慧。',
      label: '古印度篇',
      books: [
        {
          id: 'twin-cities-seal-portal',
          title: '方印开启双子城',
          sequence: '第一卷',
          summary: '两河篇留下的方形印章发光，孩子们来到印度河边，第一次认识摩亨佐-达罗和哈拉帕的上城与下城。',
          cover: './assets/indus-valley/twin-cities-seal-portal/cover.jpg',
          pdf: './assets/indus-valley/pdf/twin-cities-seal-portal.pdf',
          pages: pagesWithCover('./assets/indus-valley/twin-cities-seal-portal/cover.jpg', 'twin-cities-seal-portal', 22, 'indus-valley'),
        },
        {
          id: 'brick-drain-city',
          title: '会排水的泥砖城市',
          sequence: '第二卷',
          summary: '标准烧砖、网格街道、家用水井和覆盖排水沟，让孩子们看见城市规划怎样照顾公共卫生。',
          cover: './assets/indus-valley/brick-drain-city/cover.jpg',
          pdf: './assets/indus-valley/pdf/brick-drain-city.pdf',
          pages: pagesWithCover('./assets/indus-valley/brick-drain-city/cover.jpg', 'brick-drain-city', 22, 'indus-valley'),
        },
        {
          id: 'unread-seal-script',
          title: '读不懂的方形印章',
          sequence: '第三卷',
          summary: '方形印章和印度河文字至今未被解读，孩子们学会区分\'证据\'与\'猜测\'。',
          cover: './assets/indus-valley/unread-seal-script/cover.jpg',
          pdf: './assets/indus-valley/pdf/unread-seal-script.pdf',
          pages: pagesWithCover('./assets/indus-valley/unread-seal-script/cover.jpg', 'unread-seal-script', 22, 'indus-valley'),
        },
        {
          id: 'weights-bead-workshop',
          title: '砝码和串珠工坊',
          sequence: '第四卷',
          summary: '标准砝码、度量衡和红玉髓串珠工坊，把贸易前的\'量一量\'变成可见的数学游戏。',
          cover: './assets/indus-valley/weights-bead-workshop/cover.jpg',
          pdf: './assets/indus-valley/pdf/weights-bead-workshop.pdf',
          pages: pagesWithCover('./assets/indus-valley/weights-bead-workshop/cover.jpg', 'weights-bead-workshop', 22, 'indus-valley'),
        },
        {
          id: 'sea-route-to-ur',
          title: '单峰牛印章去远方',
          sequence: '第五卷',
          summary: '从河港到海湾，孩子们追踪一枚单峰牛 / 独角兽印章怎样经过远途贸易来到两河的乌尔。',
          cover: './assets/indus-valley/sea-route-to-ur/cover.jpg',
          pdf: './assets/indus-valley/pdf/sea-route-to-ur.pdf',
          pages: pagesWithCover('./assets/indus-valley/sea-route-to-ur/cover.jpg', 'sea-route-to-ur', 22, 'indus-valley'),
        },
        {
          id: 'children-toys-cart',
          title: '孩子们的玩具车',
          sequence: '第六卷',
          summary: '动物玩具、双轮小车、弹珠和跳格子游戏，让孩子们看见古城里的儿童也会玩、会想象、会学习。',
          cover: './assets/indus-valley/children-toys-cart/cover.jpg',
          pdf: './assets/indus-valley/pdf/children-toys-cart.pdf',
          pages: pagesWithCover('./assets/indus-valley/children-toys-cart/cover.jpg', 'children-toys-cart', 22, 'indus-valley'),
        },
        {
          id: 'river-changes-clue',
          title: '河流改道的告别谜',
          sequence: '第七卷',
          summary: '印度河文明的衰落没有单一答案；河流改道、气候变化和城市网络改变，让人们把文化带向新的地方。',
          cover: './assets/indus-valley/river-changes-clue/cover.jpg',
          pdf: './assets/indus-valley/pdf/river-changes-clue.pdf',
          pages: pagesWithCover('./assets/indus-valley/river-changes-clue/cover.jpg', 'river-changes-clue', 23, 'indus-valley'),
        },
      ],
    },
    {
      id: 'yellow-river-china',
      title: '古文明穿越之旅 · 黄河商周篇',
      subtitle: '西蒙、米拉、托比和诺诺从印度河篇结尾的远方光点出发，跟随黄河小向导阿禾和会发光的甲骨小片甲甲，走进商周时代的黄土河岸、甲骨文字、青铜铸造、玉与丝、农田季节、夯土城市、井田规则和指路星光。',
      label: 'Yellow River China',
      books: [
        {
          id: 'yellow-river-bronze-gate',
          title: '黄河边的青铜光门',
          sequence: '第一卷',
          summary: '印度河篇结尾的远方光点变成黄河边的青铜光门；门一打开就自己给出一条太简单的直线猜想——把黄土一下子连成青铜。孩子们落地黄河边、遇见老农谷爷爷和小向导阿禾，用\'听来的故事／看得到的发现／还在研究的问号\'三种贴纸，把炎黄、大禹这些老故事和粟、陶、夯土、骨片、青铜这些发现分到上下两条河道里排好，拆掉门上的错误直线，按时间收集八条线索，才让门缓缓打开，门后是通往后续八卷的竹简路线图。',
          cover: './assets/yellow-river-china/yellow-river-bronze-gate/cover.jpg',
          pdf: null,
          pages: pagesWithCover('./assets/yellow-river-china/yellow-river-bronze-gate/cover.jpg', 'yellow-river-bronze-gate', 26, 'yellow-river-china'),
        },
        {
          id: 'oracle-bone-questions',
          title: '甲骨上的小问题',
          sequence: '第二卷',
          summary: '续第一卷黎明出发，孩子们走进安静的甲骨整理小屋，围绕一片刻着\'雨\'和\'田\'的发光甲骨展开\'逐步解锁\'解谜：用七把证据钥匙边做边学——分清材料、裂纹与刻线、拓印、古人为何提问、烤裂记问的方法、能猜的图形字与还认不出的符号，再靠比对很多片读懂一点；诺诺嗅出残片拼合却仍缺一块，最后诚实地只读出\'大概问田里下不下雨\'、答案因残缺归为问号，把\'读懂一部分不是全部\'写进侦探笔记，甲甲的光转向青铜。',
          cover: './assets/yellow-river-china/oracle-bone-questions/cover.jpg',
          pdf: null,
          pages: pagesWithCover('./assets/yellow-river-china/oracle-bone-questions/cover.jpg', 'oracle-bone-questions', 22, 'yellow-river-china'),
        },
        {
          id: 'bronze-casting-workshop',
          title: '青铜器怎样合起来',
          sequence: '第三卷',
          summary: '续第二卷青铜线索，阿禾带孩子们走进安全距离外的青铜作坊，遇见铸工师傅铜娘；他们同时拼两块板——\'范拼图\'（怎么做：找金属、配铜锡、做模压纹、外范分块、留范芯、合范对齐、安全试浇、敲范找范线、合作）和\'青铜小路\'四站点地图（从哪来：材料会走路、方法会走路也在本地变样、先后不是高低）。青铜小路被铺成一张明确的传播路径图，孩子们顺着丝帛地图摆出四个站点脚印——两河与西亚的早期金属火花、草原与中亚的交换路、河西走廊往东进黄河、长江流域与三星堆和中原各自变出新样子；甲甲还开三扇\'文明小窗\'回顾前几本的尼罗河、两河、印度河，那里的人也在找矿、交换、做金属器、留下记号，强调\'考古学家找到很多线索\'\'可能有不止一条路\'，是交流与本地改造、不是谁教会谁的单线故事。孩子们亲手量并合力抬起纸板\'后母戊鼎\'轮廓、拼缩小泥范、给后母戊鼎/四羊方尊/利簋/大盂鼎做名片，拓印并读一点青铜上的金文（回扣甲骨文但不混同）。在\'材料进步台阶/工具试验台\'上，他们用石/骨/木/陶/纯铜/青铜的冷样品排出一道材料台阶，懂得青铜比石木骨更硬、能铸复杂形状、更耐用、能做容器礼器乐器和工具零件、还能铸上金文记事；卷末再上一层台阶认识铁器——铁矿到处都有、最适合做大家天天用得上的农具（锄/铲/犁尖冷模型，绝非武器），让更多人都能有结实工具，但商周贵重的青铜礼器、乐器和金文记录依旧重要。最终明白青铜不是一个人灵光一闪，而是很多材料、很多步骤、远方交流和很多双手合作的结果，材料一层层进步、文化交流有先后却无高低（适合不同用途，不是谁更高级）。',
          cover: './assets/yellow-river-china/bronze-casting-workshop/cover.jpg',
          pdf: null,
          pages: pagesWithCover('./assets/yellow-river-china/bronze-casting-workshop/cover.jpg', 'bronze-casting-workshop', 32, 'yellow-river-china'),
        },
        {
          id: 'jade-silk-thread',
          title: '玉和丝的细线索',
          sequence: '第四卷',
          summary: '续第三卷滚到工作台边的玉色小珠，阿禾带孩子们走进黄河边一间安静的\'细活作坊\'，遇见又做玉又做丝的师傅桑婶；围绕一颗发光玉珠和一根丝线展开逐步解锁：用\'玉的慢工\'和\'丝的细线\'两条证据轨加一张材料交换地图——先比玉的硬度与光泽、试着用木刀刻不动，再用沙绳加水的安全模型慢慢磨玉、钻孔，辨认璧、琮、璜、珠的形状并做用途卡；接着把蚕→桑叶→茧→缫丝→纺线→织布排成顺序，亲手缫一根长丝、搓线证明软丝也很结实、在简单织机上织几行；用听来的故事／看到的发现／还在研究三种贴纸分清传说与证据，顺着河流和村落摆出材料交换脚印（回扣第三卷青铜小路、先后不是高低、不是谁教谁），还开文明小窗温柔回顾尼罗河、两河、印度河也在做细珠和织物。最后明白玉和丝不是用来炫耀的宝贝，而是材料、慢工、工具、交换、礼仪和审美的结果——漂亮的东西背后常常有很多步骤、很多双手。结尾丝线在地图上连到田地，甲甲的光转向粮食与季节，引向第五卷。',
          cover: './assets/yellow-river-china/jade-silk-thread/cover.jpg',
          pdf: null,
          pages: pagesWithCover('./assets/yellow-river-china/jade-silk-thread/cover.jpg', 'jade-silk-thread', 24, 'yellow-river-china'),
        },
        {
          id: 'millet-rice-seasons',
          title: '粟田和稻田的季节表',
          sequence: '第五卷',
          summary: '续第四卷丝线一直连到田地，阿禾带孩子们走进黄河边的粟田，再遇见第一卷的老农谷爷爷（本卷不新增成年人）。围绕一只空的木头\'季节转盘\'展开逐步解锁：先认粟、黍旱作与（地图小窗里）南方稻作的不同，懂\'粮食不是突然有的、是一代代选种选出来的\'，再看作物会跨文化旅行——气候和土先给每种庄稼挑个家（黄河旱地宜粟黍耐旱、南方暖湿宜稻、小麦大麦适合西亚中亚的环境），但作物和种植方法会跟着人、车、河路、山口和交换路线跨地域跨文化来回传播，人们再按本地气候土壤选择改造；孩子们把历史故事里的作物来源分成本地作物（粟黍、稻）和交流传入（小麦大麦考古线索显示很早顺交流路线从西边来到中国并本地化）两类；玉米土豆等很晚才从更远地方来的作物，只作为今天饭碗小窗里的补充小知识，不进入商周历史故事，强调先后不是高低、不是谁教谁；然后按播种→除草→拔节→抽穗→收割→晒粮→入仓七个阶段一格格点亮季节表，并把看天看影的观察理成农时记号，明白这是\'节气想法的小种子\'，后来很长时间才慢慢理得更全、不是一天定好的。其间托比立日影尺、量雨杯，米拉把河水高低画进地图、排作物卡，西蒙记季节表和节气小种子，诺诺嗅谷粒、杂草和老鼠洞。用石镰、陶罐、磨盘、粮仓窖穴当看得到的证据，用三种贴纸（听来的／看到的／还在研究）分清传说与证据，脚印交换地图和文明小窗温柔回扣尼罗河小麦大麦、两河灌溉水渠、印度河稻麦豆。结尾还开一扇\'今天的饭碗小窗\'：粟黍稻今天仍在，小米粥、黄米糕、米饭都有，只是很多地方主食换了、选择更多了，老粮食没消失也不分高低。最后明白粮食靠长期看天看地、选种、很多双手和交换。一场小雨让大家躲进夯土墙旁的门洞，阿禾说城和家也有自己的线索，甲甲的光转向夯土城，引向第六卷。',
          cover: './assets/yellow-river-china/millet-rice-seasons/cover.jpg',
          pdf: null,
          pages: pagesWithCover('./assets/yellow-river-china/millet-rice-seasons/cover.jpg', 'millet-rice-seasons', 25, 'yellow-river-china'),
        },
        {
          id: 'rammed-earth-city',
          title: '夯土城里的街和井',
          sequence: '第六卷',
          summary: '续第五卷雨中躲门洞，孩子们走进黄河边一座夯土城遗址，用\'逐步解锁\'方式集齐五把证据钥匙——夯土墙的层、木柱洞与房子、街巷车辙、水井与排水、作坊与灰坑——亲手量墙层、做小夯土模型、连柱洞复原房子、画街巷、标水井、分公共和自家空间，拆掉\'城＝只有一座王宫加一圈打仗的墙\'的太简单猜想，懂得城是很多普通人的日常生活连在一起；并用一页\'建筑材料会选地方\'小知识，说明黄河黄土适合夯土，夯土建筑传统很悠久，后世不少边墙/长城段也能见到夯土或土石夯筑痕迹，同时别处也会因材料不同用石头、土坯、砖等，这只是就地取材与环境适应，不做全卷跨文明回顾、不排高低。全程谨慎区分\'看到的证据 / 听来的故事 / 还在研究\'。本卷不新增成年人，只有三个孩子、诺诺、阿禾和甲甲。',
          cover: './assets/yellow-river-china/rammed-earth-city/cover.jpg',
          pdf: null,
          pages: pagesWithCover('./assets/yellow-river-china/rammed-earth-city/cover.jpg', 'rammed-earth-city', 22, 'yellow-river-china'),
        },
        {
          id: 'well-field-rules',
          title: '九宫格田地的规则谜',
          sequence: '第七卷',
          summary: '井田制以九宫格田地谜题登场，孩子们学会区分古书记载、理想图像和考古证据。',
          cover: './assets/yellow-river-china/well-field-rules/cover.jpg',
          pdf: null,
          pages: pagesWithCover('./assets/yellow-river-china/well-field-rules/cover.jpg', 'well-field-rules', 21, 'yellow-river-china'),
        },
      ],
    },

    {
      id: 'ancient-wars',
      title: '古文明穿越之旅 · 古代战争篇',
      subtitle: '西蒙、米拉、托比和诺诺穿越美吉多、卡迭石、特洛伊、牧野、赤壁等十五场跨文明经典战役。每到一处，孩子们先靠自己的旅行笔记、地图和观察能力认清时代与地点，再以"从远方爱琴海来的小客人、小谋士"自我介绍，逐步获得历史人物信任。他们不是去打仗，而是当观察者和小帮手，在历史本来就会发生的关键处轻轻推一把，读懂战争背后的智慧、勇气、后勤与人心，更明白战争的代价和和平的可贵。',
      label: '古代战争篇',
      books: [
        {
          id: 'megiddo-first-record',
          title: '最早写进史书的那一仗',
          sequence: '第一卷',
          summary: '孩子们再次穿越到古埃及，偶遇法老图特摩斯三世的大军、自我介绍后成为小谋士，在美吉多城下发现这是人类最早被详细记录下来的战役。',
          cover: './assets/ancient-wars/megiddo-first-record/cover.jpg',
          pdf: './assets/ancient-wars/pdf/megiddo-first-record.pdf',
          pages: pagesWithCover('./assets/ancient-wars/megiddo-first-record/cover.jpg', 'megiddo-first-record', 30, 'ancient-wars'),
        },
        {
          id: 'kadesh-first-treaty',
          title: '打成平手之后的和平约定',
          sequence: '第二卷',
          summary: '在埃及与赫梯的卡迭石之战后，孩子们帮忙抄写并传递人类已知最早的和平条约。',
          cover: './assets/ancient-wars/kadesh-first-treaty/cover.jpg',
          pdf: './assets/ancient-wars/pdf/kadesh-first-treaty.pdf',
          pages: pagesWithCover('./assets/ancient-wars/kadesh-first-treaty/cover.jpg', 'kadesh-first-treaty', 22, 'ancient-wars'),
        },
        {
          id: 'trojan-horse',
          title: '肚子里藏着秘密的大木马',
          sequence: '第三卷',
          summary: '在传说中的特洛伊城下，孩子们看懂了那只大木马的计谋，也学会了不要轻易相信‘天上掉下来的礼物’。',
          cover: './assets/ancient-wars/trojan-horse/cover.jpg',
          pdf: './assets/ancient-wars/pdf/trojan-horse.pdf',
          pages: pagesWithCover('./assets/ancient-wars/trojan-horse/cover.jpg', 'trojan-horse', 24, 'ancient-wars'),
        },
        {
          id: 'muye-hearts',
          title: '人心比兵器更厉害',
          sequence: '第四卷',
          summary: '在中国的牧野之战，孩子们既见证了周武王‘前徒倒戈’的真实胜利，又学会了分清《封神演义》里的哪吒、雷震子与历史上的吕尚、利簋。',
          cover: './assets/ancient-wars/muye-hearts/cover.jpg',
          pdf: './assets/ancient-wars/pdf/muye-hearts.pdf',
          pages: pagesWithCover('./assets/ancient-wars/muye-hearts/cover.jpg', 'muye-hearts', 30, 'ancient-wars'),
        },
        {
          id: 'chengpu-retreat',
          title: '退一步反而赢了',
          sequence: '第五卷',
          summary: '在晋楚城濮之战，孩子们看晋文公‘退避三舍’守信用计，懂得守诺言也是一种智慧。',
          cover: './assets/ancient-wars/chengpu-retreat/cover.jpg',
          pdf: './assets/ancient-wars/pdf/chengpu-retreat.pdf',
          pages: pagesWithCover('./assets/ancient-wars/chengpu-retreat/cover.jpg', 'chengpu-retreat', 22, 'ancient-wars'),
        },
        {
          id: 'cyrus-babylon',
          title: '不流一滴血进城',
          sequence: '第六卷',
          summary: '波斯王居鲁士兵不血刃拿下巴比伦，孩子们见识到聪明和宽容也能赢得胜利。',
          cover: './assets/ancient-wars/cyrus-babylon/cover.jpg',
          pdf: './assets/ancient-wars/pdf/cyrus-babylon.pdf',
          pages: pagesWithCover('./assets/ancient-wars/cyrus-babylon/cover.jpg', 'cyrus-babylon', 23, 'ancient-wars'),
        },
        {
          id: 'marathon-runner',
          title: '一路跑回家报信的人',
          sequence: '第七卷',
          summary: '在希腊的马拉松平原，孩子们陪着报信的人长跑送捷报，知道了‘马拉松’长跑的由来。',
          cover: './assets/ancient-wars/marathon-runner/cover.jpg',
          pdf: './assets/ancient-wars/pdf/marathon-runner.pdf',
          pages: pagesWithCover('./assets/ancient-wars/marathon-runner/cover.jpg', 'marathon-runner', 22, 'ancient-wars'),
        },
        {
          id: 'thermopylae-pass',
          title: '山口里挡住千军万马',
          sequence: '第八卷',
          summary: '在温泉关狭窄的山口，孩子们明白合适的地形能让少数人挡住大军，也读懂了勇气与代价。',
          cover: './assets/ancient-wars/thermopylae-pass/cover.jpg',
          pdf: './assets/ancient-wars/pdf/thermopylae-pass.pdf',
          pages: pagesWithCover('./assets/ancient-wars/thermopylae-pass/cover.jpg', 'thermopylae-pass', 22, 'ancient-wars'),
        },
        {
          id: 'salamis-strait',
          title: '把大船引进窄海湾',
          sequence: '第九卷',
          summary: '在萨拉米斯海战，孩子们先帮雅典人把家人安全渡到岛上，再看地米斯托克利用狭窄的海湾以小胜大，懂得选对地方、齐心听信号、先护好家人，比力气大更重要。',
          cover: './assets/ancient-wars/salamis-strait/cover.jpg',
          pdf: './assets/ancient-wars/pdf/salamis-strait.pdf',
          pages: pagesWithCover('./assets/ancient-wars/salamis-strait/cover.jpg', 'salamis-strait', 22, 'ancient-wars'),
        },
        {
          id: 'guiling-rescue-zhao',
          title: '不去救赵，先去打魏',
          sequence: '第十卷',
          summary: '孙膑‘围魏救赵’，孩子们学会遇到难题时换个角度，攻其必救。',
          cover: './assets/ancient-wars/guiling-rescue-zhao/cover.jpg',
          pdf: './assets/ancient-wars/pdf/guiling-rescue-zhao.pdf',
          pages: pagesWithCover('./assets/ancient-wars/guiling-rescue-zhao/cover.jpg', 'guiling-rescue-zhao', 24, 'ancient-wars'),
        },
        {
          id: 'gaugamela-formation',
          title: '排好队形的大决战',
          sequence: '第十一卷',
          summary: '在高加米拉，孩子们用天文知识安抚月食恐慌、看亚历山大用纪律和巧妙的队形以少胜多对阵庞大的波斯军，懂得配合比人多更重要；还认识了少年亚历山大与战后的希腊化文明交流。',
          cover: './assets/ancient-wars/gaugamela-formation/cover.jpg',
          pdf: './assets/ancient-wars/pdf/gaugamela-formation.pdf',
          pages: pagesWithCover('./assets/ancient-wars/gaugamela-formation/cover.jpg', 'gaugamela-formation', 26, 'ancient-wars'),
        },
        {
          id: 'kalinga-ashoka',
          title: '国王为什么放下了刀',
          sequence: '第十二卷',
          summary: '羯陵伽之战后，孩子们用‘三色陶片·安心角’帮救济长者倾听失去家园的人，也见证强大的阿育王看见痛苦后放下了刀。',
          cover: './assets/ancient-wars/kalinga-ashoka/cover.jpg',
          pdf: './assets/ancient-wars/pdf/kalinga-ashoka.pdf',
          pages: pagesWithCover('./assets/ancient-wars/kalinga-ashoka/cover.jpg', 'kalinga-ashoka', 26, 'ancient-wars'),
        },
        {
          id: 'changping-supply',
          title: '不能只会纸上谈兵',
          sequence: '第十三卷',
          summary: '孩子们先在邯郸听完璧归赵、将相和、马服君赵奢的故事，认识赵国群英，再到长平后方帮普通士兵写竹简家书，看到智慧、团结、实战经验与粮道人心如何决定一场战役。',
          cover: './assets/ancient-wars/changping-supply/cover.jpg',
          pdf: './assets/ancient-wars/pdf/changping-supply.pdf',
          pages: pagesWithCover('./assets/ancient-wars/changping-supply/cover.jpg', 'changping-supply', 30, 'ancient-wars'),
        },
        {
          id: 'cannae-crescent',
          title: '弯月一样的包围圈',
          sequence: '第十四卷',
          summary: '在坎尼会战，孩子们看汉尼拔用‘新月阵’以少围多，惊叹于巧妙的战术设计。',
          cover: './assets/ancient-wars/cannae-crescent/cover.jpg',
          pdf: './assets/ancient-wars/pdf/cannae-crescent.pdf',
          pages: pagesWithCover('./assets/ancient-wars/cannae-crescent/cover.jpg', 'cannae-crescent', 24, 'ancient-wars'),
        },
        {
          id: 'red-cliffs-wind',
          title: '借来的一阵东风',
          sequence: '第十五卷',
          summary: '在赤壁之战，孩子们靠\'同舟共济\'帮孙刘两营合成一条心、修好漏船同渡，远远看懂连环船的破绽与自然刮起的东南风，懂得团结合作、以弱胜强，也学会分清《三国演义》的精彩故事与真实历史。',
          cover: './assets/ancient-wars/red-cliffs-wind/cover.jpg',
          pdf: null,
          pages: pagesWithCover('./assets/ancient-wars/red-cliffs-wind/cover.jpg', 'red-cliffs-wind', 26, 'ancient-wars'),
        },
      ],
    },
  ],
};

const STORAGE_KEY = 'comic-reader-state-v1';
const TURN_DURATION = 1500;
const PRELOAD_AHEAD = 5;
const PRELOAD_BEHIND = 1;
const SERIES_TITLE_PREFIX = '古文明穿越之旅';

const els = {};
const preloadCache = new Map();
const warmedBooks = new Set();
let serviceWorkerRegistration = null;
let renderedThumbnailBookKey = '';
let pageTurnTimer = null;
let shelfScrollDrag = null;
let suppressStageClick = false;
let shelfTouchPan = null;
let suppressShelfClick = false;
let wheelTurnAccumulator = 0;
let wheelTurnDirection = 0;
let wheelTurnLocked = false;
let wheelTurnResetTimer = null;
const state = {
  activeSeriesId: 'seven-wonders',
  activeBookId: 'voyage',
  pageIndex: 0,
  view: 'shelf',
  sidebarOpen: false,
  animating: false,
  pointerStart: null,
};

function $(id) {
  return document.getElementById(id);
}

function currentSeries() {
  return LIBRARY.series.find((series) => series.id === state.activeSeriesId) || LIBRARY.series[0];
}

function currentBook() {
  const series = currentSeries();
  return series.books.find((book) => book.id === state.activeBookId) || series.books[0];
}

function splitSeriesTitle(series) {
  const title = series.title || '';
  const prefixPattern = new RegExp(`^${SERIES_TITLE_PREFIX}\\s*[·・]\\s*(.+)$`);
  const match = title.match(prefixPattern);
  if (match) {
    return { kicker: SERIES_TITLE_PREFIX, title: match[1] };
  }
  return { kicker: series.label || '系列书架', title };
}

function seriesDisplayTitle(series) {
  return splitSeriesTitle(series).title;
}

function seriesKicker(series) {
  return splitSeriesTitle(series).kicker;
}

function activeBookIndex(series = currentSeries()) {
  const index = series.books.findIndex((book) => book.id === state.activeBookId);
  return index >= 0 ? index : 0;
}

function clampPage(index, book = currentBook()) {
  return Math.max(0, Math.min(index, book.pages.length - 1));
}

function pageIndexFromRoute(value, book) {
  const pageNumber = Number.parseInt(value, 10);
  if (!Number.isFinite(pageNumber)) return 0;
  return clampPage(pageNumber - 1, book);
}

function saveState() {
  localStorage.setItem(
    STORAGE_KEY,
    JSON.stringify({
      activeSeriesId: state.activeSeriesId,
      activeBookId: state.activeBookId,
      pageIndex: state.pageIndex,
      view: state.view,
    }),
  );
}

function restoreState() {
  try {
    const saved = JSON.parse(localStorage.getItem(STORAGE_KEY) || '{}');
    if (!saved || typeof saved !== 'object') return;
    const series = LIBRARY.series.find((item) => item.id === saved.activeSeriesId);
    const book = series?.books.find((item) => item.id === saved.activeBookId);
    if (series && book) {
      state.activeSeriesId = series.id;
      state.activeBookId = book.id;
      state.pageIndex = clampPage(Number.isInteger(saved.pageIndex) ? saved.pageIndex : 0, book);
      state.view = saved.view === 'reader' ? 'reader' : 'shelf';
    }
  } catch {
    localStorage.removeItem(STORAGE_KEY);
  }
}

function applyHashRoute() {
  const hash = decodeURIComponent(location.hash.replace(/^#/, ''));
  if (!hash || hash === 'library') return;
  const [seriesId, bookId, pageRaw] = hash.split('/');
  const series = LIBRARY.series.find((item) => item.id === seriesId);
  const book = series?.books.find((item) => item.id === bookId);
  if (!series || !book) return;
  state.activeSeriesId = series.id;
  state.activeBookId = book.id;
  state.pageIndex = pageRaw ? pageIndexFromRoute(pageRaw, book) : 0;
  state.view = 'reader';
}

function updateHash() {
  if (state.view === 'shelf') {
    history.replaceState(null, '', '#library');
    return;
  }
  const hash = `#${state.activeSeriesId}/${state.activeBookId}/${state.pageIndex + 1}`;
  history.replaceState(null, '', hash);
}

function showToast(message) {
  els.toast.textContent = message;
  els.toast.classList.add('is-visible');
  clearTimeout(showToast.timer);
  showToast.timer = setTimeout(() => els.toast.classList.remove('is-visible'), 1300);
}

function connectionSavesData() {
  return navigator.connection?.saveData === true;
}

function runWhenIdle(callback, timeout = 1000) {
  if ('requestIdleCallback' in window) {
    window.requestIdleCallback(callback, { timeout });
    return;
  }
  window.setTimeout(callback, Math.min(timeout, 250));
}

function preloadImage(src, fetchPriority = 'auto') {
  if (!src) return Promise.resolve();
  if (preloadCache.has(src)) return preloadCache.get(src);

  const promise = new Promise((resolve, reject) => {
    const img = new Image();
    img.decoding = 'async';
    if ('fetchPriority' in img) img.fetchPriority = fetchPriority;
    img.onload = () => resolve(src);
    img.onerror = () => reject(new Error(`Image failed to load: ${src}`));
    img.src = src;
    if (img.complete && img.naturalWidth > 0) resolve(src);
  }).catch((error) => {
    preloadCache.delete(src);
    throw error;
  });

  preloadCache.set(src, promise);
  return promise;
}

function preloadPageIndexes(book, indexes, fetchPriority = 'low') {
  const urls = [...new Set(indexes)]
    .filter((index) => index >= 0 && index < book.pages.length)
    .map((index) => book.pages[index]);

  return Promise.allSettled(urls.map((url) => preloadImage(url, fetchPriority)));
}

function readingWindowIndexes(book, pageIndex = state.pageIndex) {
  const indexes = [pageIndex];
  for (let index = 1; index <= PRELOAD_AHEAD; index += 1) indexes.push(pageIndex + index);
  for (let index = 1; index <= PRELOAD_BEHIND; index += 1) indexes.push(pageIndex - index);
  return indexes.filter((index) => index >= 0 && index < book.pages.length);
}

function preloadReadingWindow(book = currentBook()) {
  return preloadPageIndexes(book, readingWindowIndexes(book), 'high');
}

function sendCacheUrlsToServiceWorker(urls) {
  if (!('serviceWorker' in navigator)) return;
  const worker = navigator.serviceWorker.controller || serviceWorkerRegistration?.active;
  if (!worker) return;
  worker.postMessage({ type: 'CACHE_URLS', urls });
}

function sendBookToServiceWorker(book) {
  sendCacheUrlsToServiceWorker([book.cover, ...book.pages, book.pdf].filter(Boolean));
}

function warmBookInBackground(book, startIndex = 0) {
  if (!book || warmedBooks.has(book.id) || connectionSavesData()) return;
  warmedBooks.add(book.id);
  sendBookToServiceWorker(book);

  const orderedIndexes = Array.from({ length: book.pages.length }, (_, index) => (startIndex + index) % book.pages.length);
  let cursor = 0;

  const warmNextBatch = () => {
    const batch = orderedIndexes.slice(cursor, cursor + 2);
    cursor += batch.length;
    preloadPageIndexes(book, batch, 'low').finally(() => {
      if (cursor < orderedIndexes.length) runWhenIdle(warmNextBatch, 1400);
    });
  };

  runWhenIdle(warmNextBatch, 1200);
}

function warmBookStart(book) {
  if (!book || connectionSavesData()) return;
  preloadPageIndexes(book, [0, 1, 2, 3], 'low');
}

function registerServiceWorker() {
  if (!('serviceWorker' in navigator)) return;
  window.addEventListener('load', () => {
    navigator.serviceWorker
      .register('./sw.js')
      .then((registration) => {
        serviceWorkerRegistration = registration;
        if (state.view === 'reader') sendBookToServiceWorker(currentBook());
      })
      .catch(() => {});
  });
}

function setSidebar(open) {
  state.sidebarOpen = open;
  els.appShell.classList.toggle('sidebar-is-open', open);
  els.scrim.hidden = !open;
}

function isDrawerSidebar() {
  return window.matchMedia?.('(max-width: 1190px)').matches ?? false;
}

function cancelPageTurn() {
  resetWheelTurnState();
  if (pageTurnTimer) {
    window.clearTimeout(pageTurnTimer);
    pageTurnTimer = null;
  }
  state.animating = false;
  state.pointerStart = null;
  els.pageStack.querySelectorAll('.page-turn-layer').forEach((layer) => layer.remove());
  els.pageImage.classList.remove('is-hidden');
  els.imageLoader.classList.remove('is-visible');
}

function scrollSeriesTabIntoView(seriesId = state.activeSeriesId, behavior = 'smooth') {
  requestAnimationFrame(() => {
    els.seriesTabs
      ?.querySelector(`[data-series-toggle="${seriesId}"]`)
      ?.scrollIntoView({ block: 'nearest', behavior });
  });
}

function scrollBookCardIntoView(bookId = state.activeBookId, behavior = 'smooth') {
  requestAnimationFrame(() => {
    els.bookGrid
      ?.querySelector(`[data-book-card="${bookId}"]`)
      ?.scrollIntoView({ block: 'nearest', behavior });
  });
}

function clampRatio(value) {
  return Math.max(0, Math.min(1, value));
}

function shelfBookIndexFromScrollRatio(ratio, series = currentSeries()) {
  return Math.max(0, Math.min(series.books.length - 1, Math.round(ratio * (series.books.length - 1))));
}

function shelfScrollRatioFromBookIndex(index, series = currentSeries()) {
  return series.books.length <= 1 ? 0 : index / (series.books.length - 1);
}

function shelfScrollLabel(index, series = currentSeries()) {
  const book = series.books[index];
  if (!book) return '';
  return `${index + 1} / ${series.books.length} · ${book.sequence} · ${book.title}`;
}

function updateShelfScrollThumb(ratio, index = shelfBookIndexFromScrollRatio(ratio)) {
  if (els.shelfScrollRail.hidden) return;
  const series = currentSeries();
  const safeIndex = Math.max(0, Math.min(index, series.books.length - 1));
  const label = shelfScrollLabel(safeIndex, series);
  els.shelfScrollLabel.textContent = String(safeIndex + 1);
  els.shelfScrollThumb.setAttribute('aria-valuemin', '1');
  els.shelfScrollThumb.setAttribute('aria-valuemax', String(series.books.length));
  els.shelfScrollThumb.setAttribute('aria-valuenow', String(safeIndex + 1));
  els.shelfScrollThumb.setAttribute('aria-valuetext', label);
  els.shelfScrollThumb.title = label;

  requestAnimationFrame(() => {
    const railHeight = els.shelfScrollRail.clientHeight;
    const thumbHeight = els.shelfScrollThumb.offsetHeight;
    const maxTop = Math.max(0, railHeight - thumbHeight);
    els.shelfScrollThumb.style.top = `${Math.round(clampRatio(ratio) * maxTop)}px`;
  });
}

function updateShelfScrollRail() {
  const canUseRail = state.view === 'shelf' && currentSeries().books.length > 1;
  els.shelfScrollRail.hidden = !canUseRail;
  if (canUseRail) updateShelfScrollThumbFromScroll();
}

function updateShelfScrollThumbFromScroll() {
  if (shelfScrollDrag || els.shelfScrollRail.hidden) return;
  const maxScroll = Math.max(0, els.shelfView.scrollHeight - els.shelfView.clientHeight);
  const ratio = maxScroll > 0
    ? els.shelfView.scrollTop / maxScroll
    : shelfScrollRatioFromBookIndex(activeBookIndex());
  updateShelfScrollThumb(ratio);
}

function scrollShelfToRatio(ratio) {
  const safeRatio = clampRatio(ratio);
  const maxScroll = Math.max(0, els.shelfView.scrollHeight - els.shelfView.clientHeight);
  // Proportional mapping: the thumb ratio drives scrollTop 1:1, so the extremes
  // are always exact — ratio 0 fully reveals the heading + first row, ratio 1
  // fully reveals the last row. The previous discrete book-index snapping fought
  // the multi-column grid and could never reliably return to the very top.
  els.shelfView.scrollTop = maxScroll > 0 ? safeRatio * maxScroll : 0;
  const index = shelfBookIndexFromScrollRatio(safeRatio);
  updateShelfScrollThumb(safeRatio, index);
  return index;
}

function shelfRatioFromRailPointer(event) {
  const railRect = els.shelfScrollRail.getBoundingClientRect();
  const thumbHeight = els.shelfScrollThumb.offsetHeight || 58;
  const y = event.clientY - railRect.top - thumbHeight / 2;
  return clampRatio(y / Math.max(1, railRect.height - thumbHeight));
}

function beginShelfScrollDrag(event) {
  if (els.shelfScrollRail.hidden) return;
  event.preventDefault();
  shelfScrollDrag = { pointerId: event.pointerId };
  els.shelfScrollRail.classList.add('is-dragging');
  scrollShelfToRatio(shelfRatioFromRailPointer(event));
}

function moveShelfScrollDrag(event) {
  if (!shelfScrollDrag) return;
  event.preventDefault();
  scrollShelfToRatio(shelfRatioFromRailPointer(event));
}

function endShelfScrollDrag(event) {
  if (!shelfScrollDrag) return;
  event.preventDefault();
  scrollShelfToRatio(shelfRatioFromRailPointer(event));
  shelfScrollDrag = null;
  els.shelfScrollRail.classList.remove('is-dragging');
  // The rail is a scroll affordance, not a book selector. We intentionally do
  // NOT mutate state.activeBookId or call render() here. render() rebuilds
  // bookGrid.innerHTML, which resets the shelf-view scrollTop back to 0 on every
  // release, and it also reassigns state.activeBookId (a spurious selection
  // change just from scrolling). The previous code masked the scroll reset by
  // calling scrollBookCardIntoView() afterwards, but for any top-row book
  // (everything except book 0 in a multi-column grid) scrollIntoView({block:
  // 'nearest'}) snaps the card flush to the container top and pushes the shelf
  // heading off-screen -- the reported "cannot fully return to the top" bug.
  // Keeping the dragged scrollTop and only re-syncing the thumb makes the rail
  // behave like a true proportional scrollbar (ratio 0 -> top with the heading
  // and first row fully visible, ratio 1 -> bottom).
  updateShelfScrollThumbFromScroll();
}

function cancelShelfScrollDrag() {
  if (!shelfScrollDrag) return;
  shelfScrollDrag = null;
  els.shelfScrollRail.classList.remove('is-dragging');
  updateShelfScrollThumbFromScroll();
}

function beginShelfTouchPan(event) {
  if (state.view !== 'shelf' || event.pointerType === 'mouse') return;
  if (event.pointerType === 'touch' && 'ontouchstart' in window) return;
  if (event.target.closest?.('.shelf-scroll-rail')) return;
  shelfTouchPan = {
    pointerId: event.pointerId,
    x: event.clientX,
    y: event.clientY,
    scrollTop: els.shelfView.scrollTop,
    moved: false,
  };
}

function beginShelfNativeTouchPan(event) {
  if (state.view !== 'shelf' || event.touches.length !== 1) return;
  if (event.target.closest?.('.shelf-scroll-rail')) return;
  const touch = event.touches[0];
  shelfTouchPan = {
    pointerId: touch.identifier,
    x: touch.clientX,
    y: touch.clientY,
    scrollTop: els.shelfView.scrollTop,
    moved: false,
    nativeTouch: true,
  };
}

function moveShelfTouchPan(event) {
  if (!shelfTouchPan || event.pointerId !== shelfTouchPan.pointerId) return;
  moveShelfTouchPanByPoint(event.clientX, event.clientY, event);
}

function findChangedTouch(event) {
  if (!shelfTouchPan) return null;
  for (let index = 0; index < event.changedTouches.length; index += 1) {
    const touch = event.changedTouches[index];
    if (touch.identifier === shelfTouchPan.pointerId) return touch;
  }
  return null;
}

function moveShelfNativeTouchPan(event) {
  const touch = findChangedTouch(event);
  if (!touch) return;
  moveShelfTouchPanByPoint(touch.clientX, touch.clientY, event);
}

function moveShelfTouchPanByPoint(clientX, clientY, event) {
  const dy = clientY - shelfTouchPan.y;
  const xDelta = clientX - shelfTouchPan.x;
  if (!shelfTouchPan.moved) {
    if (Math.abs(dy) < 8 || Math.abs(dy) < Math.abs(xDelta) * 1.2) return;
    shelfTouchPan.moved = true;
    suppressShelfClick = true;
  }
  event.preventDefault();
  els.shelfView.scrollTop = shelfTouchPan.scrollTop - dy;
  updateShelfScrollThumbFromScroll();
}

function endShelfTouchPan(event) {
  if (!shelfTouchPan || event.pointerId !== shelfTouchPan.pointerId) return;
  endShelfTouchPanState();
}

function endShelfNativeTouchPan(event) {
  if (!findChangedTouch(event)) return;
  endShelfTouchPanState();
}

function endShelfTouchPanState() {
  const moved = shelfTouchPan.moved;
  shelfTouchPan = null;
  if (!moved) return;
  window.setTimeout(() => {
    suppressShelfClick = false;
  }, 300);
}

function cancelShelfTouchPan() {
  shelfTouchPan = null;
  suppressShelfClick = false;
}

function renderSidebar() {
  els.seriesTabs.innerHTML = LIBRARY.series
    .map((item, index) => {
      const isActive = item.id === state.activeSeriesId;
      const displayTitle = seriesDisplayTitle(item);
      const kicker = seriesKicker(item);
      return `
        <button class="series-tab ${isActive ? 'is-active' : ''}" type="button" data-series-toggle="${item.id}" role="tab" aria-selected="${isActive}">
          <span class="series-title">
            <span class="series-copy">
              <strong>${toRoman(index + 1)}. ${displayTitle}</strong>
              <em>${kicker}</em>
            </span>
          </span>
          <small>${item.books.length} 本</small>
        </button>
      `;
    })
    .join('');
}

function renderShelf() {
  const series = currentSeries();
  els.shelfEyebrow.textContent = seriesKicker(series);
  els.shelfHeading.textContent = seriesDisplayTitle(series);
  els.shelfCount.textContent = `${series.books.length} 本漫画书`;
  els.bookGrid.innerHTML = series.books
    .map(
      (book) => `
        <article class="book-card ${book.id === state.activeBookId ? 'is-current' : ''}" data-book-card="${book.id}">
          <button class="cover-button" type="button" data-open-book="${book.id}" aria-label="阅读${book.title}">
            <img src="${book.cover}" alt="${book.title}封面" loading="eager" decoding="async" />
          </button>
          <div class="book-card-body">
            <p>${book.sequence} · ${book.pages.length} 页</p>
            <h3>${book.title}</h3>
            <span>${book.summary}</span>
          </div>
          <div class="book-card-actions">
            <button class="primary-button" type="button" data-open-book="${book.id}">
              <span aria-hidden="true">▶</span>
              <span>开始阅读</span>
            </button>
            ${book.pdf ? `<a class="ghost-link" href="${book.pdf}" target="_blank" rel="noreferrer">PDF</a>` : ''}
          </div>
        </article>
      `,
    )
    .join('');
}

function renderTopbar() {
  const series = currentSeries();
  const book = currentBook();
  els.seriesName.textContent = seriesDisplayTitle(series);
  els.currentBookTitle.textContent = state.view === 'reader' ? book.title : '漫画书架';
  if (book.pdf) els.pdfButton.href = book.pdf;
  els.pdfButton.classList.toggle('is-hidden', state.view !== 'reader' || !book.pdf);
  els.shelfButton.classList.toggle('is-hidden', state.view !== 'reader');
}

function renderThumbnails() {
  const book = currentBook();
  const bookKey = `${state.activeSeriesId}/${book.id}`;
  if (renderedThumbnailBookKey !== bookKey) {
    els.thumbnailStrip.innerHTML = book.pages
      .map(
        (page, index) => `
          <button class="thumb-button" type="button" data-page="${index}" aria-label="第${index + 1}页">
            <img src="${page}" alt="" loading="lazy" decoding="async" />
            <span>${index + 1}</span>
          </button>
        `,
      )
      .join('');
    renderedThumbnailBookKey = bookKey;
  }

  els.thumbnailStrip.querySelectorAll('.thumb-button').forEach((button) => {
    const active = Number(button.dataset.page) === state.pageIndex;
    button.classList.toggle('is-active', active);
    button.setAttribute('aria-current', active ? 'page' : 'false');
  });

  const activeThumb = els.thumbnailStrip.querySelector('.thumb-button.is-active');
  activeThumb?.scrollIntoView({ inline: 'center', block: 'nearest', behavior: 'auto' });
}

function updateReaderControls() {
  const book = currentBook();
  els.bookKicker.textContent = book.sequence;
  els.readerTitle.textContent = book.title;
  els.pageBadge.textContent = `${state.pageIndex + 1} / ${book.pages.length}`;
  els.pageSlider.max = String(book.pages.length);
  els.pageSlider.value = String(state.pageIndex + 1);
  els.prevButton.disabled = state.pageIndex === 0;
  els.nextButton.disabled = state.pageIndex === book.pages.length - 1;
  els.prevHotspot.disabled = state.pageIndex === 0;
  els.nextHotspot.disabled = state.pageIndex === book.pages.length - 1;
  renderThumbnails();
  preloadReadingWindow(book);
}

function setBaseImage(book = currentBook()) {
  const src = book.pages[state.pageIndex];
  if (els.pageImage.getAttribute('src') === src && els.pageImage.complete) {
    els.imageLoader.classList.remove('is-visible');
    preloadReadingWindow(book);
    warmBookInBackground(book, state.pageIndex);
    return;
  }

  els.imageLoader.classList.add('is-visible');
  els.pageImage.onload = () => {
    els.imageLoader.classList.remove('is-visible');
    preloadReadingWindow(book);
    warmBookInBackground(book, state.pageIndex);
  };
  els.pageImage.onerror = () => {
    els.imageLoader.classList.remove('is-visible');
    showToast('这一页暂时无法载入');
  };
  preloadImage(src, 'high').catch(() => {});
  els.pageImage.src = src;
  els.pageImage.alt = `${book.title} 第${state.pageIndex + 1}页`;
}

function renderReader() {
  const book = currentBook();
  state.pageIndex = clampPage(state.pageIndex, book);
  setBaseImage(book);
  updateReaderControls();
}

function render() {
  renderSidebar();
  renderShelf();
  renderTopbar();
  els.shelfView.hidden = state.view !== 'shelf';
  els.readerView.hidden = state.view !== 'reader';
  els.appShell.classList.toggle('reader-mode', state.view === 'reader');
  updateShelfScrollRail();
  if (state.view === 'reader') renderReader();
  saveState();
  updateHash();
}

function openBook(bookId, pageIndex = 0) {
  const series = currentSeries();
  const book = series.books.find((item) => item.id === bookId);
  if (!book) return;
  state.activeBookId = book.id;
  state.pageIndex = clampPage(pageIndex, book);
  state.view = 'reader';
  resetWheelTurnState();
  setSidebar(false);
  render();
  warmBookInBackground(book, state.pageIndex);
}

function goToShelf() {
  cancelPageTurn();
  resetWheelTurnState();
  state.view = 'shelf';
  render();
  setSidebar(isDrawerSidebar());
  requestAnimationFrame(() => {
    els.shelfView.scrollTop = 0;
  });
}

function switchSeries(seriesId) {
  const series = LIBRARY.series.find((item) => item.id === seriesId);
  if (!series) return;
  state.activeSeriesId = series.id;
  state.activeBookId = series.books[0].id;
  state.pageIndex = 0;
  state.view = 'shelf';
  render();
  els.shelfView.scrollTop = 0;
  updateShelfScrollRail();
  scrollSeriesTabIntoView(series.id, 'auto');
}

function toggleSeries(seriesId) {
  const series = LIBRARY.series.find((item) => item.id === seriesId);
  if (!series) return;
  switchSeries(series.id);
}

function createPageTurnLayer(src, className, withBack = false) {
  const sheet = document.createElement('div');
  sheet.className = className;

  const image = new Image();
  image.src = src;
  image.alt = '';
  image.className = 'page-image page-turn-image';
  sheet.append(image);

  if (withBack) {
    const back = document.createElement('span');
    back.className = 'page-turn-back';

    const shade = document.createElement('span');
    shade.className = 'page-turn-shade';

    const curl = document.createElement('span');
    curl.className = 'page-turn-curl';

    sheet.append(back, shade, curl);
  }

  return { sheet, image };
}

function animateToPage(nextIndex, direction) {
  const book = currentBook();
  const targetIndex = clampPage(nextIndex, book);
  if (targetIndex === state.pageIndex || state.animating) return;

  const oldSrc = book.pages[state.pageIndex];
  const newSrc = book.pages[targetIndex];
  const under = createPageTurnLayer(newSrc, 'page-turn-layer page-turn-under');
  const over = createPageTurnLayer(oldSrc, `page-turn-layer page-turn-over ${direction}`, true);

  state.animating = true;
  els.imageLoader.classList.add('is-visible');
  els.pageImage.classList.add('is-hidden');
  els.pageStack.append(under.sheet, over.sheet);
  state.pageIndex = targetIndex;
  updateReaderControls();
  saveState();
  updateHash();

  under.image.onload = () => {
    els.imageLoader.classList.remove('is-visible');
  };
  under.image.onerror = () => {
    els.imageLoader.classList.remove('is-visible');
    showToast('这一页暂时无法载入');
  };
  if (under.image.complete && under.image.naturalWidth > 0) {
    els.imageLoader.classList.remove('is-visible');
  }

  preloadImage(newSrc, 'high')
    .then(() => els.imageLoader.classList.remove('is-visible'))
    .catch(() => null);

  if (pageTurnTimer) window.clearTimeout(pageTurnTimer);
  pageTurnTimer = window.setTimeout(() => {
    pageTurnTimer = null;
    if (state.view !== 'reader') return;
    els.pageImage.onload = () => {
      els.imageLoader.classList.remove('is-visible');
    };
    els.pageImage.onerror = () => {
      els.imageLoader.classList.remove('is-visible');
      showToast('这一页暂时无法载入');
    };
    els.pageImage.src = newSrc;
    els.pageImage.alt = `${book.title} 第${state.pageIndex + 1}页`;
    els.pageImage.classList.remove('is-hidden');
    over.sheet.remove();
    under.sheet.remove();
    state.animating = false;
    if (els.pageImage.complete && els.pageImage.naturalWidth > 0) {
      els.imageLoader.classList.remove('is-visible');
    }
    warmBookInBackground(book, state.pageIndex);
  }, TURN_DURATION);
}

function nextPage() {
  const book = currentBook();
  if (state.pageIndex >= book.pages.length - 1) {
    showToast('已经是最后一页');
    return;
  }
  animateToPage(state.pageIndex + 1, 'next');
}

function prevPage() {
  if (state.pageIndex <= 0) {
    showToast('已经是第一页');
    return;
  }
  animateToPage(state.pageIndex - 1, 'prev');
}

function jumpToPage(index) {
  const direction = index > state.pageIndex ? 'next' : 'prev';
  animateToPage(index, direction);
}

function turnPageFromStagePointer(event, target) {
  if (state.view !== 'reader') return;
  if (!state.pointerStart) return;

  const dx = event.clientX - state.pointerStart.x;
  const dy = event.clientY - state.pointerStart.y;
  const absX = Math.abs(dx);
  const absY = Math.abs(dy);
  const startedOnHotspot = Boolean(state.pointerStart.hotspot);
  const hotspotDirection = state.pointerStart.hotspot;
  state.pointerStart = null;

  if (absX >= 46 && absX >= absY * 1.2) {
    suppressStageClick = true;
    if (dx < 0) nextPage();
    if (dx > 0) prevPage();
    window.setTimeout(() => {
      suppressStageClick = false;
    }, 0);
    return;
  }

  if (startedOnHotspot && absX < 10 && absY < 10) {
    if (hotspotDirection === 'next' || target === els.nextHotspot) nextPage();
    if (hotspotDirection === 'prev' || target === els.prevHotspot) prevPage();
    suppressStageClick = true;
    window.setTimeout(() => {
      suppressStageClick = false;
    }, 0);
  }
}

function handleHotspotClick(event, action) {
  if (suppressStageClick) {
    event.preventDefault();
    event.stopPropagation();
    return;
  }
  action();
}

function resetWheelTurnState() {
  wheelTurnAccumulator = 0;
  wheelTurnDirection = 0;
  if (wheelTurnResetTimer) {
    window.clearTimeout(wheelTurnResetTimer);
    wheelTurnResetTimer = null;
  }
}

function normalizedWheelDelta(event) {
  const dominantDelta = event.shiftKey && Math.abs(event.deltaY) > Math.abs(event.deltaX)
    ? event.deltaY
    : event.deltaX;
  if (event.deltaMode === WheelEvent.DOM_DELTA_LINE) return dominantDelta * 16;
  if (event.deltaMode === WheelEvent.DOM_DELTA_PAGE) return dominantDelta * els.stageShell.clientWidth;
  return dominantDelta;
}

function handleStageWheel(event) {
  if (state.view !== 'reader') return;

  const horizontalDelta = normalizedWheelDelta(event);
  const verticalDelta = event.deltaMode === WheelEvent.DOM_DELTA_LINE ? event.deltaY * 16 : event.deltaY;
  if (Math.abs(horizontalDelta) <= Math.abs(verticalDelta) * 1.15) return;

  event.preventDefault();
  if (state.animating || wheelTurnLocked) return;

  const direction = Math.sign(horizontalDelta);
  if (!direction) return;
  if (direction !== wheelTurnDirection) {
    wheelTurnDirection = direction;
    wheelTurnAccumulator = 0;
  }

  wheelTurnAccumulator += horizontalDelta;
  if (wheelTurnResetTimer) window.clearTimeout(wheelTurnResetTimer);
  wheelTurnResetTimer = window.setTimeout(resetWheelTurnState, 160);

  if (Math.abs(wheelTurnAccumulator) < 72) return;

  wheelTurnLocked = true;
  resetWheelTurnState();
  if (direction > 0) nextPage();
  if (direction < 0) prevPage();
  window.setTimeout(() => {
    wheelTurnLocked = false;
  }, 450);
}

function bindEvents() {
  els.openSidebarButton.addEventListener('click', () => setSidebar(true));
  els.closeSidebarButton.addEventListener('click', () => setSidebar(false));
  els.scrim.addEventListener('click', () => setSidebar(false));
  els.shelfButton.addEventListener('click', goToShelf);
  els.readerHomeButton.addEventListener('click', goToShelf);
  els.prevButton.addEventListener('click', prevPage);
  els.nextButton.addEventListener('click', nextPage);
  els.prevHotspot.addEventListener('click', (event) => handleHotspotClick(event, prevPage));
  els.nextHotspot.addEventListener('click', (event) => handleHotspotClick(event, nextPage));
  els.pageSlider.addEventListener('input', (event) => jumpToPage(Number(event.target.value) - 1));
  els.shelfScrollRail.addEventListener('pointerdown', beginShelfScrollDrag);
  els.shelfView.addEventListener('scroll', updateShelfScrollThumbFromScroll, { passive: true });
  els.shelfView.addEventListener('pointerdown', beginShelfTouchPan);
  els.shelfView.addEventListener('pointermove', moveShelfTouchPan);
  els.shelfView.addEventListener('pointerup', endShelfTouchPan);
  els.shelfView.addEventListener('pointercancel', cancelShelfTouchPan);
  els.shelfView.addEventListener('touchstart', beginShelfNativeTouchPan, { passive: true });
  els.shelfView.addEventListener('touchmove', moveShelfNativeTouchPan, { passive: false });
  els.shelfView.addEventListener('touchend', endShelfNativeTouchPan);
  els.shelfView.addEventListener('touchcancel', cancelShelfTouchPan);
  document.addEventListener('pointermove', moveShelfScrollDrag);
  document.addEventListener('pointerup', endShelfScrollDrag);
  document.addEventListener('pointercancel', cancelShelfScrollDrag);

  els.seriesTabs.addEventListener('click', (event) => {
    const button = event.target.closest('[data-series-toggle]');
    if (button) toggleSeries(button.dataset.seriesToggle);
  });

  els.bookGrid.addEventListener('click', (event) => {
    if (suppressShelfClick) {
      event.preventDefault();
      event.stopPropagation();
      return;
    }
    const button = event.target.closest('[data-open-book]');
    if (button) openBook(button.dataset.openBook, 0);
  });

  els.bookGrid.addEventListener('pointerover', (event) => {
    const button = event.target.closest('[data-open-book]');
    if (!button) return;
    const book = currentSeries().books.find((item) => item.id === button.dataset.openBook);
    warmBookStart(book);
  });

  els.thumbnailStrip.addEventListener('click', (event) => {
    const button = event.target.closest('[data-page]');
    if (button) jumpToPage(Number(button.dataset.page));
  });

  els.stageShell.addEventListener('pointerdown', (event) => {
    const hotspot = event.target.closest?.('.turn-hotspot');
    state.pointerStart = {
      x: event.clientX,
      y: event.clientY,
      hotspot: hotspot === els.nextHotspot ? 'next' : hotspot === els.prevHotspot ? 'prev' : null,
    };
  });

  els.stageShell.addEventListener('pointerup', (event) => {
    turnPageFromStagePointer(event, event.target);
  });

  els.stageShell.addEventListener('pointercancel', () => {
    state.pointerStart = null;
  });

  els.stageShell.addEventListener('wheel', handleStageWheel, { passive: false });

  els.stageShell.addEventListener('click', (event) => {
    if (!suppressStageClick) return;
    event.preventDefault();
    event.stopPropagation();
  });

  document.addEventListener('keydown', (event) => {
    if (state.view !== 'reader') return;
    if (event.key === 'ArrowRight' || event.key === ' ') {
      event.preventDefault();
      nextPage();
    }
    if (event.key === 'ArrowLeft') {
      event.preventDefault();
      prevPage();
    }
    if (event.key === 'Escape') setSidebar(false);
  });

  window.addEventListener('hashchange', () => {
    applyHashRoute();
    render();
  });
}

function collectElements() {
  [
    'appShell',
    'sidebar',
    'scrim',
    'closeSidebarButton',
    'openSidebarButton',
    'seriesTabs',
    'shelfButton',
    'readerHomeButton',
    'pdfButton',
    'seriesName',
    'currentBookTitle',
    'shelfView',
    'shelfEyebrow',
    'shelfHeading',
    'shelfCount',
    'bookGrid',
    'shelfScrollRail',
    'shelfScrollThumb',
    'shelfScrollLabel',
    'readerView',
    'bookKicker',
    'readerTitle',
    'pageBadge',
    'stageShell',
    'pageStack',
    'pageImage',
    'imageLoader',
    'prevHotspot',
    'nextHotspot',
    'prevButton',
    'nextButton',
    'pageSlider',
    'thumbnailStrip',
    'toast',
  ].forEach((id) => {
    els[id] = $(id);
  });
}

function init() {
  collectElements();
  restoreState();
  applyHashRoute();
  bindEvents();
  render();
  registerServiceWorker();
}

document.addEventListener('DOMContentLoaded', init);
