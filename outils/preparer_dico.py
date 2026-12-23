import io
import os
import re
import sys
import tarfile
import urllib.request
import xml.etree.ElementTree as ET

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

URL = ("https://download.freedict.org/dictionaries/eng-fra/0.1.6/"
       "freedict-eng-fra-0.1.6.src.tar.xz")
DOSSIER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
SORTIE = os.path.join(DOSSIER, "dico_en.tsv")
MOT_OK = re.compile(r"^[a-z]+(-[a-z]+)*$")


def nom(balise):
    return balise.rsplit("}", 1)[-1]


def propre(texte):
    return re.sub(r"\s+", " ", texte or "").strip()


def telecharger():
    print("Téléchargement du dictionnaire (environ 200 Ko)...")
    try:
        with urllib.request.urlopen(URL, timeout=60) as r:
            return r.read()
    except Exception as e:
        sys.exit("ERREUR de téléchargement : %s" % e)


def lire_entrees(donnees):
    with tarfile.open(fileobj=io.BytesIO(donnees), mode="r:xz") as tar:
        fichier = None
        for m in tar.getmembers():
            if m.name.endswith(".tei"):
                fichier = m
                break
        if fichier is None:
            noms = ", ".join(m.name for m in tar.getmembers()[:20])
            sys.exit("ERREUR : fichier .tei introuvable. Contenu : " + noms)
        flux = tar.extractfile(fichier)
        for _, el in ET.iterparse(flux, events=("end",)):
            if nom(el.tag) != "entry":
                continue
            mot, pron, trads = "", "", []
            for e in el.iter():
                n = nom(e.tag)
                if n == "orth" and not mot:
                    mot = propre(e.text)
                elif n == "pron" and not pron:
                    pron = propre(e.text)
                elif n == "cit" and e.get("type") == "trans":
                    for q in e.iter():
                        if nom(q.tag) == "quote":
                            t = propre(q.text)
                            if t:
                                trads.append(t)
            yield mot, pron, trads
            el.clear()


def main():
    donnees = telecharger()
    mots = {}
    for mot, pron, trads in lire_entrees(donnees):
        if len(mot) < 2 or not MOT_OK.match(mot):
            continue
        fiche = mots.setdefault(mot, {"pron": "", "trads": []})
        if pron and not fiche["pron"]:
            fiche["pron"] = pron
        for t in trads:
            if len(t) <= 60 and t not in fiche["trads"] and len(fiche["trads"]) < 3:
                fiche["trads"].append(t)

    os.makedirs(DOSSIER, exist_ok=True)
    nb = 0
    with open(SORTIE, "w", encoding="utf-8", newline="\n") as f:
        for mot in sorted(mots):
            fiche = mots[mot]
            if not fiche["trads"]:
                continue
            f.write("%s\t%s\t%s\n" % (mot, ", ".join(fiche["trads"]), fiche["pron"]))
            nb += 1

    if nb == 0:
        sys.exit("ERREUR : aucun mot gardé. Envoie-moi une capture.")
    print("Mots gardés : %d" % nb)
    print("Fichier créé : " + os.path.abspath(SORTIE))
    print("--- 5 premières lignes ---")
    with open(SORTIE, encoding="utf-8") as f:
        for i, ligne in enumerate(f):
            if i >= 5:
                break
            print(ligne.rstrip())


main()