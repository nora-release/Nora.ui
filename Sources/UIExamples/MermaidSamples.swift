// The diagrams LobeHub UI shows its Mermaid with (MIT, see LICENSE).

enum MermaidSamples {
    static let basic = #"""
    sequenceDiagram
        Alice->>John: Hello John, how are you?
        John-->>Alice: Great!
        Alice-)John: See you later!
    """#

    /// How an agent handles a request, and the request's timeline.
    static let streaming: [String] = [
        #"""
        flowchart TD
          A[User message] --> B{Has tool call?}
          B -->|Yes| C[Run tool]
          C --> D[(Vector DB)]
          D --> E[Compose answer]
          B -->|No| E
          subgraph Agent
            C
            D
          end
        """#,
        #"""
        sequenceDiagram
          participant U as User
          participant A as Agent
          participant L as LLM
          U->>A: Ask
          A->>L: Prompt
          L-->>A: Stream tokens
          loop each chunk
            A-->>U: Render
          end
          Note right of L: streaming
        """#,
    ]

    /// One of each kind of diagram Mermaid has, by its name.
    static let kinds: [(title: String, source: String)] = [
        ("Flowchart", #"""
        flowchart LR
            A[Hard edge] -->|Link text| B(Round edge)
            B --> C{Decision}
            C -->|One| D[Result one]
            C -->|Two| E[Result two]
        """#),
        ("Sequence Diagram", #"""
        sequenceDiagram
            autonumber
            Alice->>John: Hello John, how are you?
            loop HealthCheck
                John->>John: Fight against hypochondria
            end
            Note right of John: Rational thoughts!
            John-->>Alice: Great!
            John->>Bob: How about you?
            Bob-->>John: Jolly good!
        """#),
        ("Class Diagram", #"""
        classDiagram
            note "From Duck till Zebra"
            Animal <|-- Duck
            note for Duck "can fly\ncan swim\ncan dive\ncan help in debugging"
            Animal <|-- Fish
            Animal <|-- Zebra
            Animal : +int age
            Animal : +String gender
            Animal: +isMammal()
            Animal: +mate()
            class Duck{
                +String beakColor
                +swim()
                +quack()
            }
            class Fish{
                -int sizeInFeet
                -canEat()
            }
            class Zebra{
                +bool is_wild
                +run()
            }
        """#),
        ("State Diagram", #"""
        stateDiagram-v2
            [*] --> Still
            Still --> [*]

            Still --> Moving
            Moving --> Still
            Moving --> Crash
            Crash --> [*]
        """#),
        ("Entity Relationship Diagram", #"""
        erDiagram
            CUSTOMER ||--o{ ORDER : places
            ORDER ||--|{ LINE-ITEM : contains
            CUSTOMER }|..|{ DELIVERY-ADDRESS : uses
        """#),
        ("User Journey Diagram", #"""
        journey
            title My working day
            section Go to work
              Make tea: 5: Me
              Go upstairs: 3: Me
              Do work: 1: Me, Cat
            section Go home
              Go downstairs: 5: Me
              Sit down: 5: Me
        """#),
        ("Gantt", #"""
        gantt
            title A Gantt Diagram
            dateFormat YYYY-MM-DD
            section Section
                A task          :a1, 2014-01-01, 30d
                Another task    :after a1, 20d
            section Another
                Task in Another :2014-01-12, 12d
                another task    :24d
        """#),
        ("Pie Chart", #"""
        pie title Pets adopted by volunteers
            "Dogs" : 386
            "Cats" : 85
            "Rats" : 15
        """#),
        ("Quadrant Chart", #"""
        quadrantChart
            title Reach and engagement of campaigns
            x-axis Low Reach --> High Reach
            y-axis Low Engagement --> High Engagement
            quadrant-1 We should expand
            quadrant-2 Need to promote
            quadrant-3 Re-evaluate
            quadrant-4 May be improved
            Campaign A: [0.3, 0.6]
            Campaign B: [0.45, 0.23]
            Campaign C: [0.57, 0.69]
            Campaign D: [0.78, 0.34]
            Campaign E: [0.40, 0.34]
            Campaign F: [0.35, 0.78]
        """#),
        ("Requirement Diagram", #"""
        requirementDiagram

            requirement test_req {
            id: 1
            text: the test text.
            risk: high
            verifymethod: test
            }

            element test_entity {
            type: simulation
            }

            test_entity - satisfies -> test_req
        """#),
        ("Gitgraph Diagrams", #"""
        gitGraph
           commit
           commit
           branch develop
           checkout develop
           commit
           commit
           checkout main
           merge develop
           commit
           commit
        """#),
        ("Mindmap", #"""
        mindmap
          root((mindmap))
            Origins
              Long history
              ::icon(fa fa-book)
              Popularisation
                British popular psychology author Tony Buzan
            Research
              On effectiveness<br/>and features
              On Automatic creation
                Uses
                    Creative techniques
                    Strategic planning
                    Argument mapping
            Tools
              Pen and paper
              Mermaid
        """#),
        ("Timeline Diagram", #"""
        timeline
            title History of Social Media Platform
            2002 : LinkedIn
            2004 : Facebook
                 : Google
            2005 : YouTube
            2006 : Twitter
        """#),
        ("Sankey diagram", #"""
        sankey-beta

        %% source,target,value
        Electricity grid,Over generation / exports,104.453
        Electricity grid,Heating and cooling - homes,113.726
        Electricity grid,H2 conversion,27.14
        """#),
        ("XY Chart", #"""
        xychart-beta
            title "Sales Revenue"
            x-axis [jan, feb, mar, apr, may, jun, jul, aug, sep, oct, nov, dec]
            y-axis "Revenue (in $)" 4000 --> 11000
            bar [5000, 6000, 7500, 8200, 9500, 10500, 11000, 10200, 9200, 8500, 7000, 6000]
            line [5000, 6000, 7500, 8200, 9500, 10500, 11000, 10200, 9200, 8500, 7000, 6000]
        """#),
        ("Kanban Diagram", #"""
        kanban
          column1[Column Title]
            task1[Task Description]
        """#),
        ("Architecture Diagrams", #"""
        architecture-beta
            group api(cloud)[API]

            service db(database)[Database] in api
            service disk1(disk)[Storage] in api
            service disk2(disk)[Storage] in api
            service server(server)[Server] in api

            db:L -- R:server
            disk1:T -- B:server
            disk2:T -- B:db
        """#),
        ("Flowchart with HTML Labels", #"""
        flowchart LR
            subgraph "Step 1: 细胞动员"
                A["G-CSF 启动<br>化疗前24h（d-1/d0）"]
                B["使G0期白血病细胞<br>同步进入S期（DNA合成期）"]
            end
            subgraph "Step 2: 药物靶向杀伤"
                C["低剂量Ara-C<br>（S期特异性）<br>10mg/m² q12h"]
                D["阿克拉霉素<br>（嵌入DNA碱基对）<br>10-14mg/m²/d"]
            end
            subgraph "Step 3: 协同效应"
                E["G0期细胞比例↓<br>S期→G2期滞留↑<br>对阿糖胞苷敏感性↑"]
                F["正常干细胞保护<br>（G-CSF同时促进<br>正常髓系恢复）"]
            end

            A -->|"细胞周期同步"| B
            B --> C
            B --> D
            C --> E
            D --> E
            A --> F
        """#),
    ]
}
