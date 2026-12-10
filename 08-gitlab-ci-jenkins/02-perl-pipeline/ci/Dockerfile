FROM perl:5.40-slim
COPY ci/cpanfile /tmp/cpanfile
RUN cpanm --notest --installdeps /tmp && rm -rf /root/.cpanm
