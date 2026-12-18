///|
fn main {
  for opening in [@optotype.Right, Down, Left, Up] {
    let line = StringBuilder()
    line <+ "\{Repr(opening)}"
    for row in 0..<5 {
      line <+ " "
      for column in 0..<5 {
        if opening.foreground(row~, column~) {
          line <+ "1"
        } else {
          line <+ "0"
        }
      }
    }
    println(line)
  }
}
