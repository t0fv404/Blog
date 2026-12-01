export interface Heading {
  id: string;
  text: string;
  level: number;
}

export interface HeadingBranch extends Heading {
  children: HeadingBranch[];
}

export function headingTree(headings: Heading[]): HeadingBranch[] {
  const root: HeadingBranch[] = [];
  const stack: HeadingBranch[] = [];
  for (const heading of headings) {
    while ((stack.at(-1)?.level ?? 0) >= heading.level) stack.pop();
    const branch = { ...heading, children: [] };
    (stack.at(-1)?.children ?? root).push(branch);
    stack.push(branch);
  }
  return root;
}

export function titleRuns(text: string) {
  return text.split(/([\x20-\x7e]+)/).filter(Boolean).map(part => ({
    text: part,
    english: /^[\x20-\x7e]+$/.test(part) && /[A-Za-z0-9]/.test(part),
  }));
}
