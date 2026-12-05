#!/usr/bin/env python3
"""Syntax + call-resolution checker for CoD4-era GSC (QoS MP dialect).
Usage: gsc_check.py <file.gsc> [--rawroot DIR] [--builtins FILE] [--strict]
"""
import re, sys, os, argparse

KEYWORDS = {'if','else','for','while','switch','case','default','break','continue','return','thread','childthread',
            'wait','waittillframeend','self','level','game','undefined','true','false','anim'}

class Tok:
    __slots__ = ('kind','val','line')
    def __init__(s, kind, val, line): s.kind, s.val, s.line = kind, val, line
    def __repr__(s): return f'{s.kind}:{s.val}@{s.line}'

PUNCT = ['::','++','--','+=','-=','*=','/=','%=','==','!=','<=','>=','&&','||','<<','>>','|=','&=',
         '(',')','[',']','{','}',',',';',':','.','+','-','*','/','%','=','<','>','!','&','|','~','^']

def strip_comments(src):
    """Strip // and /* */ comments and /# #/ dev blocks, preserving newlines (for line numbers)."""
    out=[]; i=0; n=len(src)
    while i<n:
        if src.startswith('//',i):
            j=src.find('\n',i); i = n if j<0 else j; continue
        if src.startswith('/*',i):
            j=src.find('*/',i+2); seg = src[i: n if j<0 else j+2]; out.append('\n'*seg.count('\n')); i = n if j<0 else j+2; continue
        if src.startswith('/#',i):
            j=src.find('#/',i+2); seg = src[i: n if j<0 else j+2]; out.append('\n'*seg.count('\n')); i = n if j<0 else j+2; continue
        c=src[i]
        if c=='"':
            j=i+1
            while j<n and src[j]!='"':
                if src[j]=='\\': j+=1
                j+=1
            out.append(src[i:j+1]); i=j+1; continue
        out.append(c); i+=1
    return ''.join(out)

def tokenize(src):
    toks=[]; i=0; n=len(src); line=1
    while i<n:
        c=src[i]
        if c=='\n': line+=1; i+=1; continue
        if c in ' \t\r\f\v': i+=1; continue
        if c=='#':
            m=re.match(r'#[A-Za-z_]+', src[i:]); toks.append(Tok('directive', m.group(0), line)); i+=len(m.group(0)); continue
        if c=='&' and i+1<n and src[i+1]=='"':
            j=i+2
            while j<n and src[j]!='"':
                if src[j]=='\\': j+=1
                j+=1
            toks.append(Tok('lstring', src[i:j+1], line)); i=j+1; continue
        if c=='"':
            j=i+1
            while j<n and src[j]!='"':
                if src[j]=='\\': j+=1
                j+=1
            if j>=n: raise SyntaxError(f'line {line}: unterminated string')
            toks.append(Tok('string', src[i:j+1], line)); i=j+1; continue
        m=re.match(r'(\d+\.\d*|\.\d+|\d+)([eE][+-]?\d+)?', src[i:])
        if m and (c.isdigit() or (c=='.' and i+1<n and src[i+1].isdigit())):
            toks.append(Tok('number', m.group(0), line)); i+=len(m.group(0)); continue
        m=re.match(r'[A-Za-z_][A-Za-z0-9_]*(\\[A-Za-z_][A-Za-z0-9_]*)*', src[i:])
        if m:
            v=m.group(0)
            toks.append(Tok('path' if '\\' in v else 'ident', v, line)); i+=len(v); continue
        for p in PUNCT:
            if src.startswith(p,i):
                toks.append(Tok('punct', p, line)); i+=len(p); break
        else:
            raise SyntaxError(f'line {line}: unexpected character {c!r}')
    toks.append(Tok('eof','',line))
    return toks

class Parser:
    def __init__(s, toks):
        s.t=toks; s.p=0; s.funcs={}; s.includes=[]; s.calls=[]  # calls: (name, path_or_None, line, is_method)
    def peek(s,k=0): return s.t[s.p+k]
    def next(s): tok=s.t[s.p]; s.p+=1; return tok
    def at(s, val): tok=s.peek(); return tok.kind=='punct' and tok.val==val
    def atkw(s, kw): tok=s.peek(); return tok.kind=='ident' and tok.val.lower()==kw
    def expect(s, val):
        tok=s.next()
        if not (tok.kind=='punct' and tok.val==val): raise SyntaxError(f'line {tok.line}: expected {val!r} got {tok.val!r}')
        return tok
    def ident(s):
        tok=s.next()
        if tok.kind!='ident': raise SyntaxError(f'line {tok.line}: expected identifier got {tok.val!r}')
        return tok
    # ---- file ----
    def parse_file(s):
        while s.peek().kind!='eof':
            tok=s.peek()
            if tok.kind=='directive':
                s.next()
                if tok.val.lower()=='#include':
                    pt=s.next()
                    if pt.kind not in ('path','ident'): raise SyntaxError(f'line {pt.line}: bad include')
                    s.includes.append(pt.val); s.expect(';')
                elif tok.val.lower()=='#using_animtree':
                    s.expect('('); s.next(); s.expect(')'); s.expect(';')
                else: raise SyntaxError(f'line {tok.line}: unknown directive {tok.val}')
                continue
            s.parse_function()
    def parse_function(s):
        name=s.ident(); s.expect('(')
        params=[]
        if not s.at(')'):
            while True:
                params.append(s.ident().val)
                if s.at(','): s.next(); continue
                break
        s.expect(')')
        if name.val.lower() in s.funcs: raise SyntaxError(f'line {name.line}: duplicate function {name.val}')
        s.funcs[name.val.lower()]=(len(params), name.line)
        s.parse_block()
    # ---- statements ----
    def parse_block(s):
        s.expect('{')
        while not s.at('}'):
            if s.peek().kind=='eof': raise SyntaxError('unexpected end of file (missing })')
            s.parse_stmt()
        s.expect('}')
    def parse_stmt(s):
        tok=s.peek()
        if s.at('{'): return s.parse_block()
        if s.at(';'): s.next(); return
        if tok.kind=='ident':
            kw=tok.val.lower()
            if kw=='if':
                s.next(); s.expect('('); s.parse_expr(); s.expect(')'); s.parse_stmt()
                if s.atkw('else'): s.next(); s.parse_stmt()
                return
            if kw=='while':
                s.next(); s.expect('('); s.parse_expr(); s.expect(')'); s.parse_stmt(); return
            if kw=='for':
                s.next(); s.expect('(')
                if not s.at(';'): s.parse_simple_stmt()
                s.expect(';')
                if not s.at(';'): s.parse_expr()
                s.expect(';')
                if not s.at(')'): s.parse_simple_stmt()
                s.expect(')'); s.parse_stmt(); return
            if kw=='switch':
                s.next(); s.expect('('); s.parse_expr(); s.expect(')'); s.expect('{'); seen=set()
                while not s.at('}'):
                    if s.atkw('case'):
                        s.next(); ct=s.peek(); s.parse_primary(); s.expect(':')
                        key=ct.val.lower()
                        if key in seen: raise SyntaxError(f'line {ct.line}: duplicate case {ct.val}')
                        seen.add(key)
                    elif s.atkw('default'):
                        s.next(); s.expect(':')
                    else:
                        s.parse_stmt()
                s.expect('}'); return
            if kw in ('break','continue'):
                s.next(); s.expect(';'); return
            if kw=='return':
                s.next()
                if not s.at(';'): s.parse_expr()
                s.expect(';'); return
            if kw=='wait':
                s.next(); s.parse_expr(); s.expect(';'); return
            if kw=='waittillframeend':
                s.next()
                if s.at('('): s.next(); s.expect(')')
                s.expect(';'); return
        s.parse_simple_stmt(); s.expect(';')
    def parse_simple_stmt(s):
        """assignment, ++/--, or call statement (optionally with object and thread)."""
        start=s.p
        e=s.parse_expr()
        # e is a descriptor dict
        if e['kind'] in ('call',): return
        if e['kind']=='lvalue':
            tok=s.peek()
            if tok.kind=='punct' and tok.val in ('=','+=','-=','*=','/=','%=','|=','&='):
                s.next(); s.parse_expr(); return
            if tok.kind=='punct' and tok.val in ('++','--'):
                s.next(); return
            raise SyntaxError(f'line {tok.line}: expression is not a statement')
        raise SyntaxError(f'line {s.peek().line}: expression is not a statement')
    # ---- expressions ----
    BIN_PREC=[('||',),('&&',),('|',),('^',),('&',),('==','!='),('<','>','<=','>='),('<<','>>'),('+','-'),('*','/','%')]
    def parse_expr(s, prec=0):
        if prec==len(s.BIN_PREC): return s.parse_unary()
        left=s.parse_expr(prec+1)
        while True:
            tok=s.peek()
            if tok.kind=='punct' and tok.val in s.BIN_PREC[prec]:
                s.next(); right=s.parse_expr(prec+1); left={'kind':'value'}
            else: return left
    def parse_unary(s):
        tok=s.peek()
        if tok.kind=='punct' and tok.val in ('!','-','~'):
            s.next(); s.parse_unary(); return {'kind':'value'}
        return s.parse_postfix()
    def parse_call_args(s):
        s.expect('('); n=0
        if not s.at(')'):
            while True:
                s.parse_expr(); n+=1
                if s.at(','): s.next(); continue
                break
        s.expect(')'); return n
    def parse_call_tail(s, obj_kind, allow_thread=True):
        """After an optional object: [thread] (path::)?name(args) | [[expr]](args). Returns descriptor or None if not a call."""
        tok=s.peek(); threaded=False
        if tok.kind=='ident' and tok.val.lower() in ('thread','childthread'):
            if not allow_thread: return None
            s.next(); threaded=True; tok=s.peek()
        if tok.kind=='punct' and tok.val=='[' and s.peek(1).kind=='punct' and s.peek(1).val=='[':
            s.next(); s.next(); s.parse_expr(); s.expect(']'); s.expect(']'); s.parse_call_args()
            return {'kind':'call'}
        if tok.kind=='path' and s.peek(1).kind=='punct' and s.peek(1).val=='::':
            s.next(); s.next(); name=s.ident()
            if s.at('('):
                n=s.parse_call_args(); s.calls.append((name.val, tok.val, name.line, obj_kind is not None, n)); return {'kind':'call'}
            raise SyntaxError(f'line {name.line}: expected call after path::name')
        if tok.kind=='ident' and tok.val.lower() not in KEYWORDS and s.peek(1).kind=='punct' and s.peek(1).val=='(':
            s.next(); n=s.parse_call_args(); s.calls.append((tok.val, None, tok.line, obj_kind is not None, n)); return {'kind':'call'}
        if threaded: raise SyntaxError(f'line {tok.line}: expected call after thread')
        return None
    def parse_postfix(s):
        tok=s.peek()
        # function pointer ::name or path::name (not followed by call)
        if tok.kind=='punct' and tok.val=='::':
            s.next(); s.ident(); return {'kind':'value'}
        if tok.kind=='path':
            if s.peek(1).kind=='punct' and s.peek(1).val=='::':
                if s.peek(3).kind=='punct' and s.peek(3).val=='(':
                    return s.parse_call_tail(None)
                s.next(); s.next(); s.ident(); return {'kind':'value'}
            raise SyntaxError(f'line {tok.line}: unexpected path {tok.val}')
        # [[ptr]](args) call
        if tok.kind=='punct' and tok.val=='[' and s.peek(1).kind=='punct' and s.peek(1).val=='[':
            return s.parse_call_tail(None)
        # plain call
        if tok.kind=='ident' and tok.val.lower() not in KEYWORDS and s.peek(1).kind=='punct' and s.peek(1).val=='(':
            c=s.parse_call_tail(None)
            return s.parse_postfix_chain(c)
        if tok.kind=='ident' and tok.val.lower() in ('thread','childthread'):
            return s.parse_call_tail(None)
        prim=s.parse_primary()
        return s.parse_postfix_chain(prim)
    def parse_postfix_chain(s, prim):
        while True:
            if s.at('.'):
                s.next(); s.ident(); prim={'kind':'lvalue'}; continue
            if s.at('[') and not (s.peek(1).kind=='punct' and s.peek(1).val=='['):
                s.next(); s.parse_expr(); s.expect(']'); prim={'kind':'lvalue'}; continue
            break
        # method call: obj call(...)  (object must be lvalue/self/level/paren/call-result)
        if prim['kind'] in ('lvalue','paren','call'):
            c=s.parse_call_tail(prim['kind'])
            if c is not None: return s.parse_postfix_chain(c)
        return prim
    def parse_primary(s):
        tok=s.next()
        if tok.kind in ('number','string','lstring'): return {'kind':'value'}
        if tok.kind=='punct':
            if tok.val=='(':
                s.parse_expr()
                if s.at(','):
                    s.next(); s.parse_expr(); s.expect(','); s.parse_expr(); s.expect(')'); return {'kind':'value'}
                s.expect(')'); return {'kind':'paren'}
            if tok.val=='[':
                s.expect(']'); return {'kind':'value'}
            raise SyntaxError(f'line {tok.line}: unexpected {tok.val!r}')
        if tok.kind=='ident':
            v=tok.val.lower()
            if v in ('true','false','undefined'): return {'kind':'value'}
            if v in ('self','level','game','anim'): return {'kind':'lvalue'}
            if v in KEYWORDS: raise SyntaxError(f'line {tok.line}: unexpected keyword {tok.val}')
            return {'kind':'lvalue'}
        raise SyntaxError(f'line {tok.line}: unexpected token {tok.val!r}')

def parse(src):
    p=Parser(tokenize(strip_comments(src))); p.parse_file(); return p

def file_defs(rawroot, path):
    fp=os.path.join(rawroot, path.replace('\\','/')+'.gsc')
    if not os.path.exists(fp): return None
    try:
        q=parse(open(fp,'rb').read().decode('latin1')); return q.funcs
    except SyntaxError as e:
        return None

def main():
    ap=argparse.ArgumentParser(); ap.add_argument('file'); ap.add_argument('--rawroot'); ap.add_argument('--builtins'); ap.add_argument('--strict',action='store_true')
    a=ap.parse_args()
    src=open(a.file,'rb').read().decode('latin1')
    p=parse(src)
    print(f'OK syntax: {a.file}  functions={len(p.funcs)} calls={len(p.calls)} includes={p.includes}')
    if a.builtins:
        builtins=set(l.strip().lower() for l in open(a.builtins) if l.strip())
        builtins |= {'waittill','endon','notify','waittillmatch'}
        inc_defs={}
        for inc in p.includes:
            d=file_defs(a.rawroot, inc) if a.rawroot else None
            if d is None: print(f'WARN: cannot resolve include {inc}')
            else: inc_defs.update(d)
        bad=0; pathcache={}
        for name, path, line, is_method, nargs in p.calls:
            ln=name.lower()
            if path:
                if not a.rawroot:
                    print(f'WARN line {line}: {path}::{name} not checked (pass --rawroot <extracted scripts dir> to verify it)'); continue
                if path.lower() not in pathcache: pathcache[path.lower()]=file_defs(a.rawroot, path)
                d=pathcache[path.lower()]
                if d is None: print(f'ERROR line {line}: cannot resolve file {path}'); bad+=1
                elif ln not in d: print(f'ERROR line {line}: {path}::{name} not defined in that file'); bad+=1
                elif nargs > d[ln][0]: print(f'ERROR line {line}: {path}::{name} called with {nargs} args, defined with {d[ln][0]}'); bad+=1
                continue
            if ln in p.funcs:
                if nargs > p.funcs[ln][0]: print(f'ERROR line {line}: {name} called with {nargs} args, defined with {p.funcs[ln][0]}'); bad+=1
                continue
            if ln in inc_defs or ln in builtins: continue
            print(f'ERROR line {line}: unknown function {name}()'); bad+=1
        # arity check for local functions
        print(f'call resolution: {"OK" if not bad else str(bad)+" problems"}')
        if bad and a.strict: sys.exit(1)

if __name__=='__main__': main()
