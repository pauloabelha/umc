/- Generated from the archived literal tag graph; all visits kernel-checked. -/
import CallerTag

namespace UMC.CallerTag

set_option maxRecDepth 3500
example : observeTrace 44 (begin (.read .zero) false) =
    [(16, false, false), (17, true, false), (19, false, true), (18, true, true), (18, false, false), (19, true, false), (21, false, true), (20, true, true), (20, false, false), (21, true, false), (25, false, true), (24, true, true), (24, false, false), (25, true, false), (1, false, false), (0, true, false), (8, false, true), (9, true, true), (0, false, true), (1, true, true), (3, false, true), (2, true, true), (2, false, false), (3, true, false), (5, false, true), (4, true, true), (4, false, false), (5, true, false), (9, false, false), (8, true, false), (24, false, true), (25, true, true), (16, false, true), (17, true, true), (19, false, true), (18, true, true), (18, false, false), (19, true, false), (21, false, true), (20, true, true), (20, false, false), (21, true, false), (25, false, false), (24, true, false)] := rfl
example : run 44 (begin (.read .zero) false) =
    some ⟨64, 4294770684⟩ := rfl
example : observeTrace 44 (begin (.read .positive) false) =
    [(0, false, false), (1, true, false), (3, false, true), (2, true, true), (2, false, false), (3, true, false), (5, false, true), (4, true, true), (4, false, false), (5, true, false), (9, false, true), (8, true, true), (8, false, false), (9, true, false), (17, false, false), (16, true, false), (10, false, true), (11, true, true), (4, false, true), (5, true, true), (0, false, true), (1, true, true), (3, false, true), (2, true, true), (2, false, false), (3, true, false), (5, false, false), (4, true, false), (11, false, false), (10, true, false), (26, false, true), (27, true, true), (20, false, true), (21, true, true), (16, false, true), (17, true, true), (19, false, true), (18, true, true), (18, false, false), (19, true, false), (21, false, false), (20, true, false), (27, false, false), (26, true, false)] := rfl
example : run 44 (begin (.read .positive) false) =
    some ⟨66, 4294770684⟩ := rfl
example : observeTrace 28 (begin (.arm) false) =
    [(12, false, true), (13, true, true), (2, false, true), (3, true, true), (0, false, false), (1, true, false), (3, false, false), (2, true, false), (7, false, true), (6, true, true), (6, false, false), (7, true, false), (13, false, false), (12, true, false), (28, false, true), (29, true, true), (18, false, true), (19, true, true), (16, false, false), (17, true, false), (19, false, false), (18, true, false), (23, false, true), (22, true, true), (22, false, false), (23, true, false), (29, false, false), (28, true, false)] := rfl
example : run 28 (begin (.arm) false) =
    some ⟨68, 4294967295⟩ := rfl
example : observeTrace 28 (begin (.clear .zero) false) =
    [(6, false, true), (7, true, true), (2, false, true), (3, true, true), (0, false, false), (1, true, false), (3, false, false), (2, true, false), (7, false, false), (6, true, false), (15, false, true), (14, true, true), (14, false, false), (15, true, false), (22, false, true), (23, true, true), (18, false, true), (19, true, true), (16, false, false), (17, true, false), (19, false, false), (18, true, false), (23, false, false), (22, true, false), (31, false, true), (30, true, true), (30, false, false), (31, true, false)] := rfl
example : run 28 (begin (.clear .zero) false) =
    some ⟨69, 4294967295⟩ := rfl
example : observeTrace 28 (begin (.clear .positive) false) =
    [(14, false, true), (15, true, true), (6, false, true), (7, true, true), (2, false, true), (3, true, true), (0, false, false), (1, true, false), (3, false, false), (2, true, false), (7, false, false), (6, true, false), (15, false, false), (14, true, false), (30, false, true), (31, true, true), (22, false, true), (23, true, true), (18, false, true), (19, true, true), (16, false, false), (17, true, false), (19, false, false), (18, true, false), (23, false, false), (22, true, false), (31, false, false), (30, true, false)] := rfl
example : run 28 (begin (.clear .positive) false) =
    some ⟨70, 4294967295⟩ := rfl
example : observeTrace 44 (begin (.read .zero) true) =
    [(16, false, true), (17, true, true), (19, false, true), (18, true, true), (18, false, false), (19, true, false), (21, false, true), (20, true, true), (20, false, false), (21, true, false), (25, false, true), (24, true, true), (24, false, false), (25, true, false), (1, false, true), (0, true, true), (4, false, true), (5, true, true), (0, false, false), (1, true, false), (3, false, true), (2, true, true), (2, false, false), (3, true, false), (5, false, false), (4, true, false), (11, false, true), (10, true, true), (10, false, false), (11, true, false), (20, false, true), (21, true, true), (16, false, false), (17, true, false), (19, false, true), (18, true, true), (18, false, false), (19, true, false), (21, false, false), (20, true, false), (27, false, true), (26, true, true), (26, false, false), (27, true, false)] := rfl
example : run 44 (begin (.read .zero) true) =
    some ⟨65, 4294967295⟩ := rfl
example : observeTrace 44 (begin (.read .positive) true) =
    [(0, false, true), (1, true, true), (3, false, true), (2, true, true), (2, false, false), (3, true, false), (5, false, true), (4, true, true), (4, false, false), (5, true, false), (9, false, true), (8, true, true), (8, false, false), (9, true, false), (17, false, true), (16, true, true), (2, false, true), (3, true, true), (0, false, false), (1, true, false), (3, false, false), (2, true, false), (7, false, true), (6, true, true), (6, false, false), (7, true, false), (13, false, true), (12, true, true), (12, false, false), (13, true, false), (18, false, true), (19, true, true), (16, false, false), (17, true, false), (19, false, false), (18, true, false), (23, false, true), (22, true, true), (22, false, false), (23, true, false), (29, false, true), (28, true, true), (28, false, false), (29, true, false)] := rfl
example : run 44 (begin (.read .positive) true) =
    some ⟨67, 4294967295⟩ := rfl
example : observeTrace 28 (begin (.arm) true) =
    [(12, false, true), (13, true, true), (2, false, true), (3, true, true), (0, false, true), (1, true, true), (3, false, false), (2, true, false), (7, false, true), (6, true, true), (6, false, false), (7, true, false), (13, false, false), (12, true, false), (28, false, true), (29, true, true), (18, false, true), (19, true, true), (16, false, true), (17, true, true), (19, false, false), (18, true, false), (23, false, true), (22, true, true), (22, false, false), (23, true, false), (29, false, false), (28, true, false)] := rfl
example : run 28 (begin (.arm) true) =
    some ⟨68, 4294770684⟩ := rfl
example : observeTrace 28 (begin (.clear .zero) true) =
    [(6, false, true), (7, true, true), (2, false, true), (3, true, true), (0, false, true), (1, true, true), (3, false, false), (2, true, false), (7, false, false), (6, true, false), (15, false, true), (14, true, true), (14, false, false), (15, true, false), (22, false, true), (23, true, true), (18, false, true), (19, true, true), (16, false, true), (17, true, true), (19, false, false), (18, true, false), (23, false, false), (22, true, false), (31, false, true), (30, true, true), (30, false, false), (31, true, false)] := rfl
example : run 28 (begin (.clear .zero) true) =
    some ⟨69, 4294770684⟩ := rfl
example : observeTrace 28 (begin (.clear .positive) true) =
    [(14, false, true), (15, true, true), (6, false, true), (7, true, true), (2, false, true), (3, true, true), (0, false, true), (1, true, true), (3, false, false), (2, true, false), (7, false, false), (6, true, false), (15, false, false), (14, true, false), (30, false, true), (31, true, true), (22, false, true), (23, true, true), (18, false, true), (19, true, true), (16, false, true), (17, true, true), (19, false, false), (18, true, false), (23, false, false), (22, true, false), (31, false, false), (30, true, false)] := rfl
example : run 28 (begin (.clear .positive) true) =
    some ⟨70, 4294770684⟩ := rfl

end UMC.CallerTag
