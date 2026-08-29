# Regression Review Checklist

Based on [FinalProject_2026.pdf](FinalProject_2026.pdf).

## Linear

Source: [linear.Rmd](../activity1/src/activity1_linear.Rmd)

- [ ] State clearly that the goals are salary prediction and identification of key salary drivers.
- [ ] Interpret key variables from the selected cube-root model. The current standardized coefficients come from the raw full model, so they do not directly explain the selected model.
- [ ] Assess categorical variables as complete effects, not only as separate dummy coefficients; dummy magnitudes also depend on category frequency.
- [ ] Reserve the test set for final comparison. The reduced model is currently adopted partly because of its test RMSE, which leaks test information into model selection.
- [ ] Treat forward interaction selection as exploratory or validate it by cross-validation; repeated partial F-tests make the reported selection p-value optimistic.
- [ ] Explain why the cube-root model is preferred despite transformed-scale coefficients being harder to interpret in USD.
- [ ] Add conclusions and recommendations that follow directly from the selected model's results.
- [ ] Discuss realistic improvements, such as repeated cross-validation, more data, or robust regression for remaining tail observations.

## Logistic

Source: [logistic.Rmd](../activity1/src/activity1_logistic.Rmd)

- [ ] State clearly that the goal is to estimate and explain the probability of entering the top 25% salary group.
- [ ] Prepare predictors using training-data rules and apply the same factor levels and rare-location grouping to the test set.
- [ ] Exclude leakage variables, especially `salary`, `salary_in_usd`, and `is_top_25`; replace granular `job_title` with `job_category`.
- [ ] Fit a binary logistic regression model.
- [ ] Check multicollinearity, sparse categories, unstable coefficients, and complete or quasi-complete separation.
- [ ] Report odds ratios with confidence intervals and interpret which attributes increase or decrease top-25% odds.
- [ ] Note that ties at the training Q3 threshold may make the positive rate differ from exactly 25%.
- [ ] Select any classification cutoff using training data or validation only, not test outcomes.
- [ ] Evaluate with Accuracy, Precision, Recall, F1-score, and ROC-AUC; interpret Accuracy carefully because the classes are imbalanced.
- [ ] Compare against a simple majority-class benchmark and justify the selected model.
- [ ] Add conclusions, recommendations, and realistic model improvements based on the results.

## Factorial ANOVA

Nguồn: [anova.Rmd](../activity1/src/activity1_anova.Rmd) và [anova.pdf](../activity1/output/activity1_anova.pdf)

- [ ] Sửa kết luận về phương sai: các p-value của Levene đều nhỏ hơn 0.05, nên phải bác bỏ giả định phương sai bằng nhau ở cả bốn yếu tố, không phải ủng hộ giả định này.
- [ ] Nêu và áp dụng cách xử lý heteroskedasticity, chẳng hạn robust standard errors, kiểm định robust, hoặc một phép biến đổi được giải thích rõ.
- [ ] Sửa cách diễn giải thang đo của `emmeans`: mô hình dùng `log_salary` đã tạo sẵn, nên `type = "response"` không tự động back-transform. Cần exponentiate các ước lượng và contrast, đồng thời gọi chúng là geometric means hoặc giá trị gần median khi phù hợp.
- [ ] Làm cho diễn giải post-hoc khớp với bảng: bảng hiện báo chênh lệch trên log scale, còn văn bản lại diễn giải thành ratio và phần trăm salary theo USD.
- [ ] Đặt sum-to-zero contrasts trước khi dựa vào kiểm định main effect Type III, hoặc dùng kiểm định phù hợp với cách mã hóa. Việc tất cả cells đều có quan sát không tự động bảo đảm Type III dễ diễn giải.
- [ ] Không nói Kruskal–Wallis xác nhận interaction; kiểm định này chỉ kiểm tra các main effect riêng lẻ.
- [ ] Kiểm chứng giả định independence dựa trên cấu trúc lấy mẫu thực tế, hoặc diễn đạt thận trọng nếu có thể có employer, role hay cluster lặp lại.
