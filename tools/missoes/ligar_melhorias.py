"""Põe em data/ as missões de melhoria que esperam (melhorias_espera.json), depois
que as missões do Taroba, do Cachorro Ouvido, da Mariapolus e do
Ratão entrarem. Liga só quem já tem morador e a missão que libera o personagem, e pode rodar de novo.
Uso: python tools/missoes/ligar_melhorias.py"""
import json
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
DATA = HERE.parents[1] / "data"


def compact(o):
    return json.dumps(o, ensure_ascii=False)


def last_entry(text, line):
    """Acrescenta uma linha no fim de entries, sem mexer no resto do arquivo."""
    cut = text.rstrip().rfind("]")
    return text[:cut].rstrip() + ",\n    " + line + "\n  " + text[cut:]


def main():
    wait = json.loads((HERE / "melhorias_espera.json").read_text(encoding="utf-8"))
    files = {k: (DATA / f"{k}.json").read_text(encoding="utf-8") for k in ("quests", "stages", "npcs", "spots")}
    data = {k: json.loads(v)["entries"] for k, v in files.items()}
    known = {k: {e["id"] for e in v} for k, v in data.items()}
    for quest, stage in zip(wait["quests"], wait["stages"]):
        person = quest["giver"]
        npc = next((n for n in data["npcs"] if n.get("person") == person), None)
        power = next((q for q in data["quests"] if q.get("unlock") == {"character": person, "step": "personagem"}), None)
        if quest["id"] in known["quests"]:
            print("já estava:", quest["id"])
            continue
        if npc is None or power is None:
            print("ainda espera a missão do personagem:", quest["id"])
            continue
        quest = {**quest, "giver": npc["id"]}
        for c in stage["cast"]:
            c["npc"] = npc["id"] if c["npc"] == person else c["npc"]
        for b in stage["beats"]:
            if b.get("who") == person:
                b["who"] = npc["id"]
        # A ordem do arquivo é a ordem da conversa: a melhoria é a última do personagem.
        one_line = re.search(r'^ *\{"id": "%s".*$' % re.escape(power["id"]), files["quests"], re.M)
        if one_line:
            row = one_line.group(0).rstrip()
            new = row.rstrip(",") + ",\n    " + compact(quest) + ("," if row.endswith(",") else "")
            files["quests"] = files["quests"].replace(row, new, 1)
        else:
            files["quests"] = last_entry(files["quests"], compact(quest))
        files["stages"] = last_entry(files["stages"], compact(stage))
        for spot in wait["spots"]:
            if any(spot["id"] in s.get("targets", []) for s in quest["steps"]):
                files["spots"] = last_entry(files["spots"], compact(spot))
        whole = json.loads(files["npcs"])
        for n in whole["entries"]:
            if n["id"] == npc["id"]:
                n["nodes"].update(wait["nodes"][person])
                files["npcs"] = _replace_npc(files["npcs"], npc, n)
        print("ligada:", quest["id"])
    for k, text in files.items():
        json.loads(text)
        (DATA / f"{k}.json").write_text(text, encoding="utf-8")


def _replace_npc(text, old, new):
    """O morador fica numa linha só, como o Mendigo; se não estiver, o arquivo é refeito."""
    row = re.search(r'^( *)\{"id": "%s".*?(,?)$' % re.escape(old["id"]), text, re.M)
    if row:
        try:
            json.loads(row.group(0).strip().rstrip(","))
            return text[:row.start()] + row.group(1) + compact(new) + row.group(2) + text[row.end():]
        except json.JSONDecodeError:
            pass
    whole = json.loads(text)
    whole["entries"] = [new if n["id"] == old["id"] else n for n in whole["entries"]]
    return json.dumps(whole, ensure_ascii=False, indent=2) + "\n"


if __name__ == "__main__":
    main()
