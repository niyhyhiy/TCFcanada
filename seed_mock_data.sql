-- Mock data for TCF Canada schema.
-- Inserts 20 questions for A1 and B1 levels with choices, grammar notes, and vocabulary notes.

BEGIN;

INSERT INTO grammar_library (slug, title, cefr_min_code, cefr_max_code, summary, rule_details, common_errors, examples, tags)
VALUES
    ('present-etre-avoir', 'Present tense of etre and avoir', 'A1', 'A2', 'Core conjugation for etre and avoir.', 'Memorize subject-based forms and fixed expressions.', 'Mixing person endings in simple sentences.', '["Je suis etudiant.", "Nous avons un cours."]'::jsonb, '["conjugation", "present"]'::jsonb),
    ('articles-definis-indefinis', 'Definite and indefinite articles', 'A1', 'A2', 'Use le/la/les and un/une/des correctly.', 'Article depends on gender, number, and specificity.', 'Forgetting article agreement with nouns.', '["un livre", "la maison", "les amis"]'::jsonb, '["articles", "agreement"]'::jsonb),
    ('negation-ne-pas', 'Negation with ne...pas', 'A1', 'B1', 'Standard French negation pattern.', 'Place ne before verb and pas after conjugated verb.', 'Omitting ne or wrong placement with pronouns.', '["Je ne comprends pas.", "Nous n''avons pas faim."]'::jsonb, '["negation"]'::jsonb),
    ('passe-compose-avoir', 'Passe compose with avoir', 'B1', 'B2', 'Past actions using auxiliary avoir + participe passe.', 'Most transitive verbs use avoir.', 'Agreement errors with participe passe.', '["J''ai mange.", "Ils ont visite Montreal."]'::jsonb, '["past-tense", "avoir"]'::jsonb),
    ('futur-proche', 'Futur proche', 'A1', 'B1', 'Near future: aller + infinitive.', 'Conjugate aller in present + infinitive.', 'Using infinitive without aller.', '["Je vais etudier.", "On va partir."]'::jsonb, '["future"]'::jsonb),
    ('pronoms-relatifs-qui-que', 'Relative pronouns qui/que', 'B1', 'B2', 'Connect clauses with qui and que.', 'qui is subject, que is direct object.', 'Confusing qui and que roles.', '["Le livre qui est ici...", "Le film que j''aime..."]'::jsonb, '["relative-pronouns"]'::jsonb),
    ('conditionnel-politesse', 'Conditional for politeness', 'B1', 'B2', 'Use conditionnel for polite requests.', 'Base from futur stem with imparfait endings.', 'Replacing with present imperative tone.', '["Je voudrais un cafe.", "Pourriez-vous aider?"]'::jsonb, '["conditional", "politeness"]'::jsonb)
ON CONFLICT (slug) DO NOTHING;

-- Q01 A1 READING
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'A1'),
        (SELECT id FROM skill_categories WHERE code = 'READING'),
        'MCQ',
        'Completez: Je ___ etudiant a Montreal.',
        'Choisissez la forme correcte du verbe etre.',
        2
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'suis', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'es', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'sommes', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'ete', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'Avec le sujet Je, on utilise suis.', 'Reperez d''abord le sujet avant de choisir la conjugaison.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'present-etre-avoir'), 'Conjugaison de etre', 'La forme de etre depend du sujet. Je prend suis.', 'Je suis fatigue.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'etudiant', 'nom', 'A1', 'student', 'personne qui etudie', 'Masculin singulier.', 'Je suis etudiant.', 1 FROM new_q
UNION ALL
SELECT id, 'Montreal', 'nom propre', 'A1', 'Montreal', 'ville au Quebec', 'Nom de ville sans article ici.', 'J''habite a Montreal.', 2 FROM new_q;

-- Q02 A1 READING
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'A1'),
        (SELECT id FROM skill_categories WHERE code = 'READING'),
        'MCQ',
        'Choisissez l''article correct: ___ pomme est rouge.',
        'Article devant un nom feminin singulier specifique.',
        2
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'Le', FALSE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'La', TRUE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'Un', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'Des', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'Pomme est feminin singulier, on emploie La.', 'Verifiez le genre du nom avant de choisir l''article.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'articles-definis-indefinis'), 'Articles definis', 'La marque un nom feminin singulier connu.', 'La maison est grande.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'pomme', 'nom', 'A1', 'apple', 'fruit rouge ou vert', 'Nom feminin.', 'Je mange une pomme.', 1 FROM new_q
UNION ALL
SELECT id, 'rouge', 'adjectif', 'A1', 'red', 'couleur rouge', 'Accord possible avec le nom.', 'La voiture est rouge.', 2 FROM new_q;

-- Q03 A1 LISTENING-style transcript question
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'A1'),
        (SELECT id FROM skill_categories WHERE code = 'LISTENING'),
        'MCQ',
        'Dialogue: "Bonjour Madame, vous desirez?" Quelle est la bonne reponse du client?',
        'Situation au cafe.',
        3
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'Je voudrais un cafe, s''il vous plait.', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'Je suis mardi.', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'Nous avez faim.', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'Tu va ici.', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'Dans un cafe, la reponse polie est Je voudrais un cafe.', 'Utilisez les formules de politesse en contexte de service.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'conditionnel-politesse'), 'Politesse de demande', 'Je voudrais est plus poli que je veux.', 'Je voudrais un the.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'desirer', 'verbe', 'A1', 'to want/desire', 'vouloir quelque chose', 'Frequent in service interactions.', 'Que desirez-vous?', 1 FROM new_q
UNION ALL
SELECT id, 's''il vous plait', 'expression', 'A1', 'please', 'formule de politesse', 'Toujours utile a l''oral.', 'Un ticket, s''il vous plait.', 2 FROM new_q;

-- Q04 A1 WRITING
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'A1'),
        (SELECT id FROM skill_categories WHERE code = 'WRITING'),
        'MCQ',
        'Choisissez la phrase correcte pour presenter votre age.',
        'Mini production ecrite.',
        2
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'J''ai 20 ans.', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'Je suis 20 ans.', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'Je avoir 20 ans.', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'Moi est 20 ans.', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'En francais, on utilise avoir pour l''age.', 'Memorisez l''expression fixe avoir ... ans.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'present-etre-avoir'), 'Avoir pour l''age', 'On dit J''ai 20 ans, pas Je suis 20 ans.', 'Il a 30 ans.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'ans', 'nom', 'A1', 'years (age)', 'unite d''age', 'Toujours avec un nombre.', 'Elle a dix ans.', 1 FROM new_q
UNION ALL
SELECT id, 'presenter', 'verbe', 'A1', 'to introduce/present', 'donner des informations sur soi', 'Frequent in oral introductions.', 'Je me presente.', 2 FROM new_q;

-- Q05 A1 GRAMMAR
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'A1'),
        (SELECT id FROM skill_categories WHERE code = 'GRAMMAR'),
        'MCQ',
        'Mettez a la forme negative: Je comprends.',
        'Negation simple au present.',
        2
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'Je ne comprends pas.', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'Je comprends ne pas.', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'Ne je comprends pas.', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'Je pas comprends.', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'La negation entoure le verbe conjugue: ne ... pas.', 'Reperez le verbe conjugue puis placez ne avant et pas apres.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'negation-ne-pas'), 'Structure ne...pas', 'Negation standard au present.', 'Nous ne parlons pas anglais.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'comprendre', 'verbe', 'A1', 'to understand', 'saisir le sens', 'Verbe frequent en classe.', 'Je comprends la question.', 1 FROM new_q
UNION ALL
SELECT id, 'negation', 'nom', 'A1', 'negation', 'forme negative', 'Terme grammatical de base.', 'La negation change le sens.', 2 FROM new_q;

-- Q06 A1 VOCABULARY
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'A1'),
        (SELECT id FROM skill_categories WHERE code = 'VOCABULARY'),
        'MCQ',
        'Quel mot correspond a la categorie "boisson chaude"?',
        'Lexique du cafe.',
        1
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'cafe', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'chaise', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'journal', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'porte', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'Cafe est une boisson chaude courante.', 'Reliez les mots a leur categorie semantique.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'articles-definis-indefinis'), 'Nom masculin avec article', 'On dit un cafe.', 'Je prends un cafe.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'boisson', 'nom', 'A1', 'drink', 'liquide a boire', 'Nom feminin.', 'Cette boisson est froide.', 1 FROM new_q
UNION ALL
SELECT id, 'chaud', 'adjectif', 'A1', 'hot', 'a temperature elevee', 'Accord en genre et nombre.', 'Un cafe chaud.', 2 FROM new_q;

-- Q07 A1 SPEAKING
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'A1'),
        (SELECT id FROM skill_categories WHERE code = 'SPEAKING'),
        'MCQ',
        'Vous rencontrez un voisin. Que dites-vous en premier?',
        'Interaction sociale de base.',
        1
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'Bonjour, enchanté.', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'Je vais lundi.', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'Il est une table.', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'Nous faim.', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'Bonjour, enchante convient a une premiere rencontre.', 'Utilisez une salutation claire et une formule courtoise.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, title, explanation, example_sentence, position)
    SELECT id, 'Formules de salutation', 'Les expressions toutes faites sont prioritaires en interaction orale.', 'Bonjour Madame, ravi de vous rencontrer.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'enchante', 'adjectif', 'A1', 'pleased to meet you', 'formule de presentation', 'Souvent utilise avec Bonjour.', 'Bonjour, enchante.', 1 FROM new_q
UNION ALL
SELECT id, 'voisin', 'nom', 'A1', 'neighbor', 'personne qui habite a cote', 'Masculin; voisine au feminin.', 'Mon voisin est sympa.', 2 FROM new_q;

-- Q08 A1 READING
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'A1'),
        (SELECT id FROM skill_categories WHERE code = 'READING'),
        'MCQ',
        'Completez: Nous ___ un appartement a Quebec.',
        'Conjugaison de avoir avec nous.',
        2
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'avons', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'avez', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'a', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'ont', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'Avec nous, la forme correcte est avons.', 'Associez chaque pronom sujet a sa terminaison.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'present-etre-avoir'), 'Conjugaison de avoir', 'Nous + avoir = avons.', 'Nous avons deux enfants.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'appartement', 'nom', 'A1', 'apartment', 'logement en immeuble', 'Nom masculin.', 'Je loue un appartement.', 1 FROM new_q
UNION ALL
SELECT id, 'Quebec', 'nom propre', 'A1', 'Quebec', 'province canadienne', 'Nom geographique.', 'Je vis au Quebec.', 2 FROM new_q;

-- Q09 A1 WRITING
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'A1'),
        (SELECT id FROM skill_categories WHERE code = 'WRITING'),
        'MCQ',
        'Choisissez la phrase correcte pour parler de demain.',
        'Expression du futur proche.',
        2
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'Je vais etudier demain.', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'Je etudier demain.', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'Je vais etudie demain.', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'Je vais etudes demain.', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'Futur proche = aller conjugue + infinitif.', 'Si l''action est prochaine, pensez a aller + infinitif.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'futur-proche'), 'Futur proche', 'Structure tres frequente au niveau debutant.', 'On va partir ce soir.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'demain', 'adverbe', 'A1', 'tomorrow', 'jour suivant', 'Adverbe de temps.', 'Je travaille demain.', 1 FROM new_q
UNION ALL
SELECT id, 'etudier', 'verbe', 'A1', 'to study', 'apprendre', 'Infinitif regulier en -er.', 'Je vais etudier.', 2 FROM new_q;

-- Q10 A1 LISTENING
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'A1'),
        (SELECT id FROM skill_categories WHERE code = 'LISTENING'),
        'MCQ',
        'Annonce: "Le train part a huit heures." Quelle information est correcte?',
        'Comprendre une annonce simple.',
        2
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'Le train part a 8h.', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'Le train part a midi.', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'Le train arrive a 8h.', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'Le train est annule.', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'Le verbe partir indique l''heure de depart.', 'Reperez le verbe cle partir ou arriver.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, title, explanation, example_sentence, position)
    SELECT id, 'Expression de l''heure', 'A huit heures correspond a 8h.', 'Le cours commence a neuf heures.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'train', 'nom', 'A1', 'train', 'moyen de transport ferroviaire', 'Nom masculin.', 'Je prends le train.', 1 FROM new_q
UNION ALL
SELECT id, 'partir', 'verbe', 'A1', 'to leave', 'quitter un lieu', 'Souvent avec heure ou destination.', 'Le bus part bientot.', 2 FROM new_q;

-- Q11 B1 READING
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'B1'),
        (SELECT id FROM skill_categories WHERE code = 'READING'),
        'MCQ',
        'Texte: "Hier, j''ai visite le Vieux-Port." Quel temps verbal est utilise?',
        'Identification de la forme verbale.',
        4
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'Passe compose', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'Imparfait', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'Plus-que-parfait', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'Futur simple', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'J''ai visite est un passe compose avec avoir + participe passe.', 'Cherchez l''auxiliaire au present suivi du participe.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'passe-compose-avoir'), 'Passe compose', 'Action terminee dans le passe.', 'Nous avons reserve un hotel.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'visiter', 'verbe', 'B1', 'to visit', 'aller voir un lieu', 'Regular -er verb.', 'Nous avons visite Quebec.', 1 FROM new_q
UNION ALL
SELECT id, 'Vieux-Port', 'nom propre', 'B1', 'Old Port', 'quartier historique', 'Toponyme frequent au Canada francophone.', 'Le Vieux-Port est anime.', 2 FROM new_q;

-- Q12 B1 READING
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'B1'),
        (SELECT id FROM skill_categories WHERE code = 'READING'),
        'MCQ',
        'Completez: Le film ___ j''ai vu hier etait passionnant.',
        'Pronom relatif objet direct.',
        4
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'qui', FALSE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'que', TRUE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'dont', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'ou', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'Que remplace le COD film.', 'Reperez si le pronom est sujet ou objet.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'pronoms-relatifs-qui-que'), 'Qui vs que', 'Que est COD, qui est sujet.', 'Le livre que je lis est long.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'passionnant', 'adjectif', 'B1', 'exciting', 'tres interessant', 'Adjectif qualificatif.', 'Le match etait passionnant.', 1 FROM new_q
UNION ALL
SELECT id, 'film', 'nom', 'A2', 'movie', 'oeuvre cinematographique', 'Masculin.', 'Ce film est connu.', 2 FROM new_q;

-- Q13 B1 LISTENING
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'B1'),
        (SELECT id FROM skill_categories WHERE code = 'LISTENING'),
        'MCQ',
        'Audio: "Si j''avais plus de temps, je ferais du benevolat." Quelle idee est exprimee?',
        'Hypothese et conditionnel.',
        5
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'Une condition hypothetique', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'Un ordre direct', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'Un fait scientifique', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'Une promesse definitive', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'La structure si + imparfait, conditionnel exprime une hypothese.', 'Reperez si + imparfait pour identifier la valeur hypothetique.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'conditionnel-politesse'), 'Conditionnel de consequence', 'Le conditionnel sert aussi a exprimer le resultat d''une condition.', 'Si j''etais libre, je voyagerais.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'benevolat', 'nom', 'B1', 'volunteering', 'activite non remuneree', 'Frequent in social topics.', 'Elle fait du benevolat.', 1 FROM new_q
UNION ALL
SELECT id, 'hypothese', 'nom', 'B1', 'hypothesis', 'supposition', 'Terme frequent en comprehension.', 'Cette hypothese est plausible.', 2 FROM new_q;

-- Q14 B1 WRITING
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'B1'),
        (SELECT id FROM skill_categories WHERE code = 'WRITING'),
        'MCQ',
        'Choisissez la formulation la plus polie pour ecrire a une administration.',
        'Registre formel.',
        4
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'Je veux une reponse vite.', FALSE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'Je voudrais recevoir une reponse dans les meilleurs delais.', TRUE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'Repondez-moi maintenant.', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'Tu peux repondre?', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'Le conditionnel et la formule formelle sont attendus dans un courrier administratif.', 'Adaptez toujours le registre a la situation de communication.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'conditionnel-politesse'), 'Conditionnel de politesse', 'Je voudrais attenue la demande.', 'Je souhaiterais un rendez-vous.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'delai', 'nom', 'B1', 'timeframe', 'periode accordee', 'Expression: dans les meilleurs delais.', 'Merci de repondre dans ce delai.', 1 FROM new_q
UNION ALL
SELECT id, 'administration', 'nom', 'B1', 'administration', 'service public ou institution', 'Lexique de la vie civique.', 'Je contacte l''administration.', 2 FROM new_q;

-- Q15 B1 GRAMMAR
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'B1'),
        (SELECT id FROM skill_categories WHERE code = 'GRAMMAR'),
        'MCQ',
        'Choisissez la phrase correcte au passe compose.',
        'Accord et auxiliaire.',
        4
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'Nous avons fini le projet.', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'Nous sommes fini le projet.', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'Nous avons finis le projet.', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'Nous finir le projet.', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'Finir utilise avoir au passe compose. Le participe reste fini ici.', 'Identifiez l''auxiliaire du verbe avant de gerer les accords.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'passe-compose-avoir'), 'Passe compose avec avoir', 'La plupart des verbes transitifs prennent avoir.', 'Ils ont termine le rapport.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'projet', 'nom', 'B1', 'project', 'travail organise', 'Terme frequent en contexte professionnel.', 'Ce projet est important.', 1 FROM new_q
UNION ALL
SELECT id, 'finir', 'verbe', 'A2', 'to finish', 'terminer', 'Verbe regulier en -ir.', 'Je dois finir ce devoir.', 2 FROM new_q;

-- Q16 B1 VOCABULARY
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'B1'),
        (SELECT id FROM skill_categories WHERE code = 'VOCABULARY'),
        'MCQ',
        'Quel mot est le plus proche de "ameliorer"?',
        'Synonymes de niveau intermediaire.',
        3
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'perfectionner', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'detruire', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'oublier', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'ralentir', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'Perfectionner conserve l''idee de progres.', 'Cherchez le sens global positif ou negatif du mot cible.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, title, explanation, example_sentence, position)
    SELECT id, 'Synonymie lexicale', 'Le choix lexical repose sur la proximite de sens.', 'Ce cours permet d''ameliorer son francais.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'ameliorer', 'verbe', 'B1', 'to improve', 'rendre meilleur', 'Verbe courant dans les objectifs personnels.', 'Je veux ameliorer ma prononciation.', 1 FROM new_q
UNION ALL
SELECT id, 'perfectionner', 'verbe', 'B1', 'to perfect', 'ameliorer fortement', 'Synonyme nuance.', 'Elle perfectionne sa methode.', 2 FROM new_q;

-- Q17 B1 SPEAKING
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'B1'),
        (SELECT id FROM skill_categories WHERE code = 'SPEAKING'),
        'MCQ',
        'Vous devez donner votre opinion sur le teletravail. Quelle phrase est la plus argumentee?',
        'Production orale opinion.',
        4
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'Le teletravail est bien car il offre plus de flexibilite.', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'Le teletravail, oui.', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'Teletravail est.', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'Je ne sais pas.', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'La meilleure reponse donne une opinion plus une justification.', 'A B1, combinez these + argument concret.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, title, explanation, example_sentence, position)
    SELECT id, 'Exprimer une opinion', 'Utiliser car/parce que pour relier l''opinion et la cause.', 'Je prefere le bus parce que c''est economique.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'flexibilite', 'nom', 'B1', 'flexibility', 'capacite d''adaptation', 'Terme frequent dans le monde du travail.', 'Cette entreprise offre de la flexibilite.', 1 FROM new_q
UNION ALL
SELECT id, 'teletravail', 'nom', 'B1', 'remote work', 'travail a distance', 'Lexique professionnel moderne.', 'Le teletravail reduit les trajets.', 2 FROM new_q;

-- Q18 B1 LISTENING
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'B1'),
        (SELECT id FROM skill_categories WHERE code = 'LISTENING'),
        'MCQ',
        'Audio: "La reunion a ete reportee a vendredi." Que devez-vous comprendre?',
        'Comprehension d''information professionnelle.',
        3
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'La reunion n''a plus lieu jeudi.', TRUE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'La reunion est annulee definitivement.', FALSE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'La reunion est aujourd''hui.', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'La reunion dure vendredi et samedi.', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'Reportee signifie deplacee a une nouvelle date.', 'Distinguez report, annulation et confirmation.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'passe-compose-avoir'), 'Forme passive au passe compose', 'A ete reportee combine etre au passe compose + participe.', 'La date a ete modifiee.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'reporter', 'verbe', 'B1', 'to postpone', 'deplacer a plus tard', 'Tres courant en contexte de reunions.', 'On reporte la seance.', 1 FROM new_q
UNION ALL
SELECT id, 'reunion', 'nom', 'A2', 'meeting', 'rassemblement professionnel', 'Nom feminin.', 'La reunion commence a neuf heures.', 2 FROM new_q;

-- Q19 B1 WRITING
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'B1'),
        (SELECT id FROM skill_categories WHERE code = 'WRITING'),
        'MCQ',
        'Choisissez la meilleure phrase de conclusion pour un email formel.',
        'Cloture de courrier.',
        3
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'Merci, salut.', FALSE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'Je vous prie d''agreer, Madame, Monsieur, mes salutations distinguees.', TRUE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'A+', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'Bisous.', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'La formule B respecte le registre administratif formel.', 'Conservez la coherence du registre du debut a la fin du message.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, title, explanation, example_sentence, position)
    SELECT id, 'Formule epistolaire formelle', 'Les formulations fixes renforcent la politesse a l''ecrit.', 'Veuillez agreer mes salutations distinguees.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'salutations distinguees', 'expression', 'B1', 'yours sincerely', 'formule de politesse ecrite', 'Utilisee dans les lettres formelles.', 'Je vous adresse mes salutations distinguees.', 1 FROM new_q
UNION ALL
SELECT id, 'agreer', 'verbe', 'B1', 'to accept', 'recevoir favorablement', 'Souvent dans la formule Je vous prie d''agreer.', 'Veuillez agreer cette demande.', 2 FROM new_q;

-- Q20 B1 GRAMMAR
WITH new_q AS (
    INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, difficulty)
    VALUES (
        (SELECT id FROM proficiency_levels WHERE code = 'B1'),
        (SELECT id FROM skill_categories WHERE code = 'GRAMMAR'),
        'MCQ',
        'Completez: C''est un quartier ___ j''aime beaucoup.',
        'Pronom relatif objet.',
        4
    )
    RETURNING id
), ins_choices AS (
    INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
    SELECT id, 'A', 'qui', FALSE, 1 FROM new_q
    UNION ALL SELECT id, 'B', 'que', TRUE, 2 FROM new_q
    UNION ALL SELECT id, 'C', 'dont', FALSE, 3 FROM new_q
    UNION ALL SELECT id, 'D', 'ou', FALSE, 4 FROM new_q
), ins_exp AS (
    INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
    SELECT id, 'Le pronom represente COD du verbe aimer: que.', 'Testez la phrase sans pronom: j''aime ce quartier.' FROM new_q
), ins_gram AS (
    INSERT INTO question_grammar_explanations (question_id, grammar_library_id, title, explanation, example_sentence, position)
    SELECT id, (SELECT id FROM grammar_library WHERE slug = 'pronoms-relatifs-qui-que'), 'Pronom relatif que', 'Que remplace l''objet direct dans la proposition subordonnee.', 'La chanson que tu ecoutes est belle.', 1 FROM new_q
)
INSERT INTO question_vocabulary_explanations (question_id, term, part_of_speech, cefr_code, meaning_en, meaning_fr, usage_note, example_sentence, position)
SELECT id, 'quartier', 'nom', 'B1', 'district/neighborhood', 'zone d''une ville', 'Mot utile pour parler du logement.', 'Ce quartier est calme.', 1 FROM new_q
UNION ALL
SELECT id, 'beaucoup', 'adverbe', 'A2', 'a lot', 'en grande quantite', 'Intensifieur frequent.', 'J''aime beaucoup ce cafe.', 2 FROM new_q;

COMMIT;
