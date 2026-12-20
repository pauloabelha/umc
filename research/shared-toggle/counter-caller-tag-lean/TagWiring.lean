/- Generated from the archived literal bus(2,3) primitive graph. -/
namespace UMC.CallerTag.Table
def entry : Array Nat := #[32, 0, 24, 12, 28]
def destination (i : Nat) : Nat :=
  if i ≥ 96 then 71 else
    if i < 48 then
      if i < 24 then
        if i < 12 then
          if i < 6 then
            if i < 3 then
              if i == 0 then 3 else if i == 1 then 16 else 8
            else
              if i == 3 then 1 else if i == 4 then 6 else 6
          else
            if i < 9 then
              if i == 6 then 7 else if i == 7 then 14 else 4
            else
              if i == 9 then 5 else if i == 10 then 10 else 0
        else
          if i < 18 then
            if i < 15 then
              if i == 12 then 11 else if i == 13 then 22 else 8
            else
              if i == 15 then 9 else if i == 16 then 18 else 0
          else
            if i < 21 then
              if i == 18 then 15 else if i == 19 then 30 else 12
            else
              if i == 21 then 13 else if i == 22 then 26 else 4
      else
        if i < 36 then
          if i < 30 then
            if i < 27 then
              if i == 24 then 19 else if i == 25 then 48 else 16
            else
              if i == 27 then 17 else if i == 28 then 34 else 0
          else
            if i < 33 then
              if i == 30 then 23 else if i == 31 then 52 else 20
            else
              if i == 33 then 21 else if i == 34 then 40 else 8
        else
          if i < 42 then
            if i < 39 then
              if i == 36 then 27 else if i == 37 then 56 else 24
            else
              if i == 39 then 25 else if i == 40 then 36 else 4
          else
            if i < 45 then
              if i == 42 then 31 else if i == 43 then 60 else 28
            else
              if i == 45 then 29 else if i == 46 then 44 else 12
    else
      if i < 72 then
        if i < 60 then
          if i < 54 then
            if i < 51 then
              if i == 48 then 35 else if i == 49 then 20 else 4
            else
              if i == 51 then 33 else if i == 52 then 38 else 38
          else
            if i < 57 then
              if i == 54 then 39 else if i == 55 then 46 else 36
            else
              if i == 57 then 37 else if i == 58 then 42 else 32
        else
          if i < 66 then
            if i < 63 then
              if i == 60 then 43 else if i == 61 then 54 else 40
            else
              if i == 63 then 41 else if i == 64 then 50 else 32
          else
            if i < 69 then
              if i == 66 then 47 else if i == 67 then 62 else 44
            else
              if i == 69 then 45 else if i == 70 then 58 else 36
      else
        if i < 84 then
          if i < 78 then
            if i < 75 then
              if i == 72 then 51 else if i == 73 then 64 else 48
            else
              if i == 75 then 49 else if i == 76 then 2 else 32
          else
            if i < 81 then
              if i == 78 then 55 else if i == 79 then 66 else 52
            else
              if i == 81 then 53 else if i == 82 then 65 else 40
        else
          if i < 90 then
            if i < 87 then
              if i == 84 then 59 else if i == 85 then 68 else 56
            else
              if i == 87 then 57 else if i == 88 then 67 else 36
          else
            if i < 93 then
              if i == 90 then 63 else if i == 91 then 70 else 60
            else
              if i == 93 then 61 else if i == 94 then 69 else 44
end UMC.CallerTag.Table
