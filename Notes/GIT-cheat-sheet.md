# Git cheat sheet

## Git-Flow

### Ciclul complet al unui feature

```bash
git checkout develop
git-flow feature start myfeature
echo tudor >> newfile.txt
git add .
git commit -m "test commit"
git push --set-upstream origin feature/myfeature
git-flow feature finish myfeature
git push origin develop
```

### Integrate feature (bring changes from develop into feature branch - with rebase)

```bash
git checkout feature/tudor3
git rebase develop
git push -f
```

### Finish feature (after integrate - bring feature changes into develop)

```bash
git checkout develop
git merge feature/tudor3
git push
```

### How to merge develop in your feature branch without rewriting history

```bash
# Switch to your feature branch
git checkout tudor/playground

# Fetch the latest changes
git fetch origin

# Merge develop into your feature branch
git merge origin/develop

# Resolve conflicts as usual, then commit it
git add some-file.js  # Repeat for each resolved file
git commit            # at this point git will tell you the merge was successful
```

If you need to abort the merge:

```bash
git merge --abort
```

If you want to squash your commits after this merge:

```bash
git rebase -i develop
```

### Ca sa vezi diff-ul fata de develop

```bash
git log --oneline develop..
```

## How to fix conflicts

```bash
git status                       # vezi Unmerged paths
git add fisier
git commit -m "mesaj pt merge"
```

## Undo si corectari

### Daca vrei sa revii la ce e pe origin

```bash
git log origin/tudor
git reset --hard 44b7e93ba61
```

### Daca vrei sa faci un checkin de undo

```bash
git revert HEAD
```

### Adauga ceva la ultimul commit

```bash
git commit --amend
```

### Squash la ultimele 5 commituri

```bash
git rebase -i HEAD~5
git push -f
```

### Move branch by force to a different commit

```bash
git branch -f tudor 44b7e93ba61
```

### Recover a branch after a force push

```bash
git push origin :master
git reflog
git checkout 5794458
git branch master
git push origin master
```

### Pentru a schimba autorul unui commit

1. Checkout the commit we are trying to modify (03f482d6).
   ```bash
   git checkout 03f482d6
   ```
2. Make the author change.
   ```bash
   git commit --amend --author "New Author Name <New Author Email>"
   ```
3. Replace the old commit with the new one locally.
   ```bash
   git replace 03f482d6 42627abe
   ```
4. Rewrite all future commits based on the replacement.
   ```bash
   git filter-branch -- --all
   ```
5. Remove the replacement for cleanliness.
   ```bash
   git replace -d 03f482d6
   ```
6. Push the new history (after sanity checking with `git log`).
   ```bash
   git push -f
   ```

Sursa: <http://stackoverflow.com/questions/3042437/change-commit-author-at-one-specific-commit>

## Branch-uri

### Operatii pe branch-uri

| Operatie             | Comanda                |
|----------------------|------------------------|
| Listare              | `git branch`           |
| Listare remote       | `git branch -r`        |
| Creare               | `git branch nume`      |
| Creare intr-un punct | `git branch nume hash` |
| Stergere             | `git branch -d nume`   |

### Alias for local branch cleanup

In sectiunea `[alias]` din `.gitconfig`:

```ini
cleanlocal = "!git fetch -p && for branch in `git branch -vv | grep ': gone]' | awk '{print $1}'`; do git branch -D $branch; done"
```

### Cand mai ai probleme de refs la pull

```bash
git remote prune origin
```

## Tag-uri

### Cum sa cauti un tag

```bash
git tag | grep Intel
git checkout IntelligentOCR.v6.20.0-preview
```

## Diverse

### Delete all OBJ folders

```bash
find . -iname "obj" | xargs rm -rf
```
