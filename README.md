# Parser-from-YAML-format
Parser pentru un format simplificat de fisiere YAML folosind generatorul de analizoare lexicale Flex.

Nume: Moise Ioan-Vlad Grupa: 331CC

Descriere
Tema implementeaza un parser pentru un format simplificat de fisiere YAML
folosind generatorul de analizoare lexicale Flex. Programul primeste ca
argument un fisier de intrare, ii analizeaza structura
(documente, liste, dictionare, chei si valori) si afiseaza la consola o 
reprezentare ierarhica a datelor, indentata corespunzator cu puncte.

Platforma de lucru
Am realizat tema pe Linux (Ubuntu rulat prin WSL pe Windows).

Solutia aleasa si Implementare
Pentru a respecta cerinta de a folosi cat mai mult Flex si cat mai putin C, 
am structurat rezolvarea folosind Start Conditions (stari exclusive):

Starea DOCUMENT: Este starea principala unde verific nivelul de indentare
(numarand spatiile) si identific structurile de baza
(inceput de lista cu - sau chei de dictionar).

Starea EXPECT_VAL: O folosesc dupa ce am gasit o cheie sau o liniuta de lista,
pentru a identifica ce fel de valoare urmeaza
(numar, string, sau o structura inline).

Starea INLINE_OBJ: Gestioneaza structurile definite pe o
singura linie (intre [] sau {}). Aici am reguli specifice pentru a parsa 
recursiv listele sau dictionarele.

Starea FINISH_LINE: O stare ajutatoare care "consuma" restul liniei
(comentarii, spatii, newline) dupa ce am citit o valoare,
ca sa nu am probleme cu afisarea.

Pentru a diferentia numerele de string-uri fara sa parcurg sirul manual in C,
am folosit definitii Regex direct in Flex (NUMBER, QSTRING, STRING).

Afisarea se face pe masura ce se parseaza (nu stochez tot fisierul in memorie),
folosind variabile globale pentru a tine minte nivelul curent de indentare
si tipul structurii parinte (Dictionar sau Lista) in vectorul active_type.

Probleme intampinate
1.O problema mare a fost gestionarea caracterelor newline. Initial, programul 
afisa randuri goale in plus in output pentru ca regula implicita din Flex 
dadea echo la \n.Am rezolvat asta facand reguli care consuma 
explicit \n si folosind starea FINISH_LINE.

2.M-am chinuit putin cu cerinta de a inlocui cuvantul "map" cu "dict"
(problema intampinata la testul 3)
in chei fara sa modific variabila yytext sau sa folosesc functii
de string din C (strcpy). Solutia a fost sa fac inlocuirea caracter cu 
caracter doar in momentul afisarii cu printf, fara sa alterez datele citite.

Un alt caz dificil a fost detectarea corecta a dictionarelor inline care 
contin alte liste inline, dar am rezolvat folosind
stiva de stari (%option stack) pentru a reveni corect la contextul anterior.

Rulare
Programul se compileaza folosind make. Executie: ./tema fisier_input.yml
