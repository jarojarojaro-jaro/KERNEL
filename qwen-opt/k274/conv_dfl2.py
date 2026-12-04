# Workaround for b12973: Qwen4ExpTextModel.set_vocab/get_vocab_base_pre use zero-arg super(), which fails when the DFlash
# converter calls them on a DFlashModel instance (target_cls.set_vocab(self)). Same logic with explicit TextModel calls.
import json, runpy, sys
sys.path.insert(0, "/home/jaro/wt/llama-b12973"); sys.path.insert(0, "/home/jaro/wt/llama-b12973/gguf-py")
from conversion.base import TextModel
import conversion.qwen4exp as q
def set_vocab(self):
    compat = self.dir_model / "tokenizer-compat"
    if (self.dir_model / "tokenizer.json").is_file() or not (compat / "tokenizer.json").is_file():
        return TextModel.set_vocab(self)
    d = self.dir_model; self.dir_model = compat
    try: TextModel.set_vocab(self)
    finally: self.dir_model = d
def get_vocab_base_pre(self, tokenizer):
    res = TextModel.get_vocab_base_pre(self, tokenizer)
    tj = self.dir_model / "tokenizer.json"
    if res == "qwen35" and tj.is_file() and json.load(open(tj, encoding="utf-8")).get("model", {}).get("ignore_merges"):
        res = "qwen4"
    return res
q.Qwen4ExpTextModel.set_vocab = set_vocab
TextModel.get_vocab_base_pre_orig = TextModel.get_vocab_base_pre
import conversion.qwen as qq
qq.DFlashModel.get_vocab_base_pre = get_vocab_base_pre
sys.argv = ["convert_hf_to_gguf.py"] + sys.argv[1:]
runpy.run_path("/home/jaro/wt/llama-b12973/convert_hf_to_gguf.py", run_name="__main__")
